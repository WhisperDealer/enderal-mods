#include "EventProcessor.h"
#include "Utility.h"
#include "QuestMenu.h"
#include "Scaleform.h"
#include "Serialization.h"

RE::GFxValue entryList;
std::string lastQuestFormID; 
std::string dt;
bool hideCompletedState;
bool Scaleform::showOnMapStatus;
bool journalHotkey;
bool journalHotkeyFromGamepad;
uint32_t Scaleform::questTargetID;
int pendingJournalTab = -1;
// Enderal: the device the player used LAST (a button press or a mouse move; thumbsticks are ignored so
// drift cannot flip it). QJO told its menu IsGamepadEnabled(), which only says a controller is plugged
// in, so a mouse player with a controller attached saw gamepad buttons and no keyboard keys.
bool lastInputGamepad = false;

namespace {
    // The journal shows the mouse cursor only for a mouse player; QJO's menu kept it on screen with a
    // controller, and the right stick moved it (user, 2026-12-21). Follow the last-used device: drop the
    // cursor flag and close the CursorMenu for a gamepad, restore both for the mouse.
    void ShowQuestMenuCursor(bool a_show) {
        auto ui = RE::UI::GetSingleton();
        auto menu = ui->GetMenu(Scaleform::QuestMenu::MENU_NAME);
        if (!menu) {
            return;
        }
        if (a_show) {
            menu->menuFlags.set(RE::UI_MENU_FLAGS::kUsesCursor);
        } else {
            menu->menuFlags.reset(RE::UI_MENU_FLAGS::kUsesCursor);
        }
        if (a_show != ui->IsMenuOpen(RE::CursorMenu::MENU_NAME)) {
            if (auto queue = RE::UIMessageQueue::GetSingleton(); queue) {
                queue->AddMessage(RE::CursorMenu::MENU_NAME,
                                  a_show ? RE::UI_MESSAGE_TYPE::kShow : RE::UI_MESSAGE_TYPE::kHide, nullptr);
            }
        }
    }

    void NoteInputDevice(bool a_gamepad) {
        if (a_gamepad == lastInputGamepad) {
            return;
        }
        lastInputGamepad = a_gamepad;
        if (!RE::UI::GetSingleton()->IsMenuOpen(Scaleform::QuestMenu::MENU_NAME)) {
            return;
        }
        SKSE::GetTaskInterface()->AddUITask([a_gamepad]() {
            auto menu = RE::UI::GetSingleton()->GetMenu(Scaleform::QuestMenu::MENU_NAME);
            ShowQuestMenuCursor(!a_gamepad);
            if (menu && menu->uiMovie) {
                RE::GFxValue arg(a_gamepad);
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetGamepad", nullptr, &arg, 1);
            }
        });
    }
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::MenuOpenCloseEvent* event,
                                                      RE::BSTEventSource<RE::MenuOpenCloseEvent>*) {
    if (!event) {
        return RE::BSEventNotifyControl::kContinue;
    }
    if (event->opening) {
        auto ui = RE::UI::GetSingleton();
        if (event->menuName == RE::JournalMenu::MENU_NAME) {
            if (auto journal = ui->GetMenu(RE::JournalMenu::MENU_NAME); journal) {
                if (Scaleform::showOnMapStatus) {
                    std::array<RE::GFxValue, 1> targetID;
                    targetID[0] = Scaleform::questTargetID;
                    logger::info("Showing questTargetID {} on Map.", Scaleform::questTargetID);
                    journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.QJO_ShowOnMap",
                                             nullptr, targetID.data(), targetID.size());
                    Scaleform::showOnMapStatus = false;
                } else {
                    RE::GFxValue titleList;
                    entryList = RE::GFxValue();
                    journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.QJO_LoadQuests",
                                                nullptr, nullptr, 0);
                    journal->uiMovie->GetVariable(&titleList,
                                                    "_root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.TitleList");
                    if (titleList.HasMember("entryList")) {
                        logger::info("Retrieving quests data");
                        titleList.GetMember("entryList", &entryList);
                    }

                    if (pendingJournalTab >= 0) {
                        // Enderal: QJO's menu handed over to this tab (QuestMenu::SwitchJournalTab).
                        std::array<RE::GFxValue, 1> tabArg;
                        tabArg[0] = pendingJournalTab;
                        logger::info("Opening journal tab {}", pendingJournalTab);
                        journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QJO_OpenTab", nullptr,
                                                 tabArg.data(), tabArg.size());
                        pendingJournalTab = -1;
                        journalHotkey = false;
                    } else if (ui->IsMenuOpen(RE::MapMenu::MENU_NAME)) {
                        journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.QJO_EndPage",
                                                 nullptr, nullptr, 0);
                    }
                    // Enderal: the device that PRESSED the journal key decides, not whether a gamepad is active.
                    // J on the keyboard opens QJO's quest page; the gamepad's journal button opens System.
                    if (journalHotkey && !journalHotkeyFromGamepad) {
                        journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.QJO_EndPage",
                                                 nullptr, nullptr, 0);
                        journalHotkey = false;
                    } else if (journalHotkey) {
                        // QJO called SwitchPageToFront(2), but Enderal's SkyUI 6.11 ignores that argument and shows
                        // whatever tab the journal last closed on - the empty stock Quests page if that was tab 0.
                        std::array<RE::GFxValue, 1> tabArg;
                        tabArg[0] = 2;
                        journal->uiMovie->Invoke("_root.QuestJournalFader.Menu_mc.QJO_OpenTab", nullptr,
                                                 tabArg.data(), tabArg.size());
                        journalHotkey = false;
                    }
                }
            } else {
                return RE::BSEventNotifyControl::kContinue;
            }
        } else if (event->menuName == Scaleform::QuestMenu::MENU_NAME) {
            if (auto menu = ui->GetMenu(Scaleform::QuestMenu::MENU_NAME); menu) {
                // Enderal: the cursor follows the LAST-used device, not IsGamepadEnabled() (true whenever a
                // pad is connected); hiding it for a mouse player left the quest page with no cursor.
                ShowQuestMenuCursor(!lastInputGamepad);
                logger::info("Sending quests list");
                std::array<RE::GFxValue, 4> configArgs;
                std::array<RE::GFxValue, 3> headerInfo;
                std::array<RE::GFxValue, 1> gamepad;
                std::array<RE::GFxValue, 1> lastDisplayed;
                std::array<RE::GFxValue, 1> viewedQuestsString;
                std::array<RE::GFxValue, 2> playerFactions;
                std::array<RE::GFxValue, 1> hideCompleted;
                ApplyCategoryOverrides(entryList);
                configArgs[0] = entryList;
                configArgs[1] = hideCompletedState;
                configArgs[2] = mainQuestsIDs;
                configArgs[3] = factionQuestsIDs;
                headerInfo[0] = GetPlayerLevel();
                headerInfo[1] = GetPlayerXPProgression();
                GetInGameDate();
                headerInfo[2] = dt;
                gamepad[0] = lastInputGamepad;
                lastDisplayed[0] = lastQuestFormID;
                auto player = RE::PlayerCharacter::GetSingleton();
                // Enderal: the Stormcloak / Volkihar knotwork variants never apply. DLC1VampireFaction does not
                // exist, and CWSonsFaction is a dead leftover in Enderal's Skyrim.esm.
                (void)player;
                playerFactions[0] = false;
                playerFactions[1] = false;
                viewedQuestsString[0] = ConcatenateViewedQuests(Serialization::ViewedQuests);
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetLastDisplayedQuest", nullptr, lastDisplayed.data(),
                                      lastDisplayed.size());
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetViewedQuests", nullptr, viewedQuestsString.data(), 
                                      viewedQuestsString.size());
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetPlayerFactions", nullptr, playerFactions.data(), 
                                      playerFactions.size()); 
                menu->uiMovie->Invoke("_root.QuestJournal_mc.onQuestsDataComplete", nullptr, configArgs.data(),
                                      configArgs.size());
                logger::info("Quests data received!");
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetHeaderInfo", nullptr, headerInfo.data(),
                                      headerInfo.size());
                menu->uiMovie->Invoke("_root.QuestJournal_mc.SetGamepad", nullptr, gamepad.data(), gamepad.size());
            }

            if (ui->IsMenuOpen(RE::MapMenu::MENU_NAME)) {
                SetINIValue("fMaxMarkerSelectionDist:MapMenu", 0.0);
            }
        }
    }
    else if (event->menuName == Scaleform::QuestMenu::MENU_NAME) {
        SetINIValue("fMaxMarkerSelectionDist:MapMenu", 0.003);
    }

    return RE::BSEventNotifyControl::kContinue;
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(RE::InputEvent* const* eventPtr,
                                                      RE::BSTEventSource<RE::InputEvent*>*) {
    if (!eventPtr || !*eventPtr || !RE::Main::GetSingleton()->gameActive) {
        return RE::BSEventNotifyControl::kContinue;
    }

    for (auto* e = *eventPtr; e; e = e->next) {
        if (e->eventType == RE::INPUT_EVENT_TYPE::kButton) {
            NoteInputDevice(e->GetDevice() == RE::INPUT_DEVICE::kGamepad);
        } else if (e->eventType == RE::INPUT_EVENT_TYPE::kThumbstick) {
            NoteInputDevice(true);
        } else if (e->eventType == RE::INPUT_EVENT_TYPE::kMouseMove) {
            NoteInputDevice(false);
        }
    }

    auto* event = *eventPtr;

    if (event->eventType == RE::INPUT_EVENT_TYPE::kButton) {
        auto* buttonEvent = event->AsButtonEvent();
        auto dxScanCode = buttonEvent->GetIDCode();
        auto userEvent = RE::UserEvents::GetSingleton();
        if (buttonEvent->IsDown()) {
            auto ui = RE::UI::GetSingleton();
            if (buttonEvent->QUserEvent() == userEvent->cancel || buttonEvent->QUserEvent() == userEvent->tweenMenu ||
                buttonEvent->QUserEvent() == userEvent->journal) {
                if (ui->IsMenuOpen(Scaleform::QuestMenu::MENU_NAME)) {
                    SaveQuestMenuState();
                    Scaleform::QuestMenu::Hide();
                    return RE::BSEventNotifyControl::kContinue;
                } else if (buttonEvent->QUserEvent() == userEvent->journal) {
                    journalHotkey = true;
                    journalHotkeyFromGamepad = buttonEvent->GetDevice() == RE::INPUT_DEVICE::kGamepad;
                }
            //gamepad Y returns the dx code 32768 for some reason
            } else if (dxScanCode == 50 || dxScanCode == 279 || dxScanCode == 32768) {
                if (ui->IsMenuOpen(Scaleform::QuestMenu::MENU_NAME)) {
                    SaveQuestMenuState();
                }
            }
        }
    }
    return RE::BSEventNotifyControl::kContinue;
}

void SaveQuestMenuState() {
    auto ui = RE::UI::GetSingleton();
    auto menu = ui ? ui->GetMenu(Scaleform::QuestMenu::MENU_NAME) : nullptr;
    if (!menu) {
        logger::warn("Couldn't get last displayed quest.");
        return;
    }
    logger::info("Saving last quest displayed.");
    RE::GFxValue lastQuest1;
    RE::GFxValue lastQuest2;
    menu->uiMovie->GetVariable(&lastQuest1, "_root.QuestJournal_mc.currentQuest");
    if (lastQuest1.HasMember("formID")) {
        lastQuest1.GetMember("formID", &lastQuest2);
        lastQuestFormID = lastQuest2.GetString();
        logger::info("Last displayed quest: {}", lastQuestFormID);
    }
    logger::info("Saving viewed quests.");
    RE::GFxValue viewedQuestsList;
    menu->uiMovie->GetVariable(&viewedQuestsList, "_root.QuestJournal_mc.aViewedQuests");
    for (std::uint32_t i = 0; i < viewedQuestsList.GetArraySize(); ++i) {
        RE::GFxValue viewedEntry;
        viewedQuestsList.GetElement(i, &viewedEntry);
        Serialization::ViewedQuests.insert(viewedEntry.GetString());
    }
    logger::info("Saving Hide Completed state.");
    RE::GFxValue hideCompletedQuests;
    menu->uiMovie->GetVariable(&hideCompletedQuests, "_root.QuestJournal_mc.bHideCompleted");
    hideCompletedState = hideCompletedQuests.GetBool();
}

// Enderal has no eras, but the engine appends a literal ", 4E %d" to the date (SkyrimSE.exe 1.7.104).
// Drop the "4E " so the year reads "..., 8234", as the journal's patched date setter does.
static std::string StripEra(std::string a_date) {
    if (auto pos = a_date.rfind(", 4E "); pos != std::string::npos) {
        a_date.erase(pos + 2, 3);
    }
    return a_date;
}

void GetInGameDate() {
    auto calendar = RE::Calendar::GetSingleton();
    char datetime[0x200];
    calendar->GetTimeDateString(datetime, sizeof(datetime), 1);
    dt = StripEra(datetime);
}