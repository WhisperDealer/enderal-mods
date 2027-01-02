#include "EventProcessor.h"
#include "Utility.h"
#include "BestiaryMenu.h"
#include "HUDWidget.h"

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::TESActivateEvent* event,
                                                      RE::BSTEventSource<RE::TESActivateEvent>*) {
    auto actionRef = event->actionRef.get();
    auto objectActivated = event->objectActivated.get();
    if (!actionRef || !objectActivated) {
        return RE::BSEventNotifyControl::kContinue;
    }

    auto* actionBase = actionRef->GetBaseObject();
    auto* targetBase = objectActivated->GetBaseObject();
    if (!actionBase || !targetBase) {
        return RE::BSEventNotifyControl::kContinue;
    }
    if (actionBase->IsPlayer()) {
        std::string factionEditorID = "RPGUI_BestiaryAddEntryOnTalkFaction";
        RE::TESForm* recForm = RE::TESForm::LookupByEditorID(factionEditorID);
        RE::TESFaction* recFaction = skyrim_cast<RE::TESFaction*>(recForm);

        if (targetBase->Is(RE::FormType::NPC)) {
            auto actor = objectActivated->As<RE::Actor>();
            if (actor && recFaction && !actor->IsDead() && actor->IsInFaction(recFaction)) {
                logger::debug("Player activated {}, who is a member of RPGUI_BestiaryAddEntryOnTalkFaction faction",
                              targetBase->GetName());
                getBestiaryKeywords(targetBase);
            }
        }
    }
    return RE::BSEventNotifyControl::kContinue;
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::TESDeathEvent* event,
                                                      RE::BSTEventSource<RE::TESDeathEvent>*) {
    auto victim = event->actorDying.get();
    auto killer = event->actorKiller.get();
    uint8_t state = event->dead;

    // Enderal: a script can end a creature with no killer named (the Perversions), and a boss can
    // fall to its death. Such a death still counts for members of the faction below.
    if (!victim || state == 1) {
        return RE::BSEventNotifyControl::kContinue;
    }

    // A corpse placed in the world was never killed here, whatever event it raises on loading.
    constexpr std::uint32_t kStartsDead = 1 << 9;
    if (!killer && (victim->GetFormFlags() & kStartsDead)) {
        return RE::BSEventNotifyControl::kContinue;
    }

    auto* victimBase = victim->GetBaseObject();
    auto* killerBase = killer ? killer->GetBaseObject() : nullptr;
    if (!victimBase) {
        return RE::BSEventNotifyControl::kContinue;
    }

    std::string factionEditorID = "RPGUI_BestiaryAddEntryOnDeathUnique";
    RE::TESForm* recForm = RE::TESForm::LookupByEditorID(factionEditorID);
    RE::TESFaction* recFaction = skyrim_cast<RE::TESFaction*>(recForm);

    auto victimActor = victim->As<RE::Actor>();
    if ((killerBase && killerBase->IsPlayer()) || (recFaction && victimActor && victimActor->IsInFaction(recFaction))) {
        logger::debug("Player killed {}", victimBase->GetName());
        auto addedVariants = getBestiaryKeywords(victimBase);
        for (const auto& variant : addedVariants) {
            auto& data = BestiaryDataMap[variant];
            data.kills++;
            logger::info("Incremented kill count for {}: {}", variant, data.kills);

            SKSE::ModCallbackEvent modEvent("IncrementCounter");
            SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
        }
    }

    return RE::BSEventNotifyControl::kContinue;
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::TESSpellCastEvent* event,
                                                      RE::BSTEventSource<RE::TESSpellCastEvent>*) {
    if (event) {
        logger::trace("TESSpellCastEvent received");
    } else {
        logger::trace("TESSpellCastEvent is null");
        return RE::BSEventNotifyControl::kContinue;
    }

    auto caster = event->object;
    if (!caster || !caster->IsPlayerRef()) {
        logger::trace("Caster is not the player");
        return RE::BSEventNotifyControl::kContinue;
    }

    // Enderal: three staves summon creatures. A staff casts an enchantment, not a spell, so any kind
    // of magic item is taken here; a weapon is looked through to what it casts.
    auto* form = RE::TESForm::LookupByID(event->spell);
    auto* weapon = form ? form->As<RE::TESObjectWEAP>() : nullptr;
    auto* spell = weapon ? static_cast<RE::MagicItem*>(weapon->formEnchanting) : skyrim_cast<RE::MagicItem*>(form);
    if (!spell) {
        logger::trace("Spell not found");
        return RE::BSEventNotifyControl::kContinue;
    }

    logger::debug("Player cast {}", spell->GetName());
    auto addedVariants = getBestiaryKeywords(spell);
    for (const auto& variant : addedVariants) {
        if (spell->GetSpellType() == RE::MagicSystem::SpellType::kSpell ||
            spell->GetSpellType() == RE::MagicSystem::SpellType::kScroll ||
            spell->GetSpellType() == RE::MagicSystem::SpellType::kEnchantment ||
            spell->GetSpellType() == RE::MagicSystem::SpellType::kStaffEnchantment) {
            CountSummon(variant);
        } else if (spell->GetSpellType() == RE::MagicSystem::SpellType::kPower ||
                   spell->GetSpellType() == RE::MagicSystem::SpellType::kLesserPower) {
            CountTransformation(variant);
        }
    }

    return RE::BSEventNotifyControl::kContinue;
}

void EventProcessor::CountSummon(const std::string& variant) {
    auto& data = BestiaryDataMap[variant];
    data.summons++;
    logger::info("Incremented summon count for {}: {}", variant, data.summons);

    SKSE::ModCallbackEvent modEvent("IncrementCounter", variant);
    SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
}

void EventProcessor::CountTransformation(const std::string& variant) {
    auto& data = BestiaryDataMap[variant];
    data.transformations++;
    logger::info("Incremented transformation count for {}: {}", variant, data.transformations);

    SKSE::ModCallbackEvent modEvent("IncrementCounter", variant);
    SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
}

// Enderal: learning a summon (from its spell tome, which opens no book menu) unlocks the page of
// what it summons, by the keyword on the spell. Only casting it counts as a summon.
// The event says that the player learned a spell, not which: Actor::AddSpell in 1.7.104 sends it
// without ever filling in the spell. Never read event->spell; look through the learned spells.
RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::SpellsLearned::Event*,
                                                      RE::BSTEventSource<RE::SpellsLearned::Event>*) {
    SKSE::GetTaskInterface()->AddTask([this] {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player) {
            return;
        }
        const auto& learned = player->GetActorRuntimeData().addedSpells;
        logger::debug("Player learned a spell and has {}", learned.size());
        for (auto* spell : learned) {
            if (spell) {
                getBestiaryKeywords(spell);
            }
        }
    });
    return RE::BSEventNotifyControl::kContinue;
}

// Enderal: a Phasmalist's apparition is not summoned by a spell but placed by SureAI's script
// (_00E_Phasmalist_NewApparitionAlias), which announces each one with these two mod events.
RE::BSEventNotifyControl EventProcessor::ProcessEvent(const SKSE::ModCallbackEvent* event,
                                                      RE::BSTEventSource<SKSE::ModCallbackEvent>*) {
    if (!event) {
        return RE::BSEventNotifyControl::kContinue;
    }
    const std::string_view name = event->eventName.c_str() ? event->eventName.c_str() : "";
    const bool summoned = name == "Phasmalist_ApparationSummon";
    if (summoned || name == "Phasmalist_ApparationUnSummon") {
        // The event comes from a script thread.
        SKSE::GetTaskInterface()->AddTask([this, summoned] { OnApparition(summoned); });
    } else if (name == "Theriantrophist_Transformed") {
        // A Lycanthrope changes by drinking a potion whose script casts the wolf form
        // (_00E_Theriantrophist_PlayerAsWerewolf); it sends this once the change is done.
        SKSE::GetTaskInterface()->AddTask([this] {
            logger::debug("Player took on the wolf form");
            for (const auto& variant : unlockVariants({"LYCANTHROPE"})) {
                CountTransformation(variant);
            }
        });
    }
    return RE::BSEventNotifyControl::kContinue;
}

// The Phasmalist's workbench shows the apparition in its tank and, on leaving, puts back the one
// that was out before. Neither is a summon by the player.
void EventProcessor::OnApparition(bool summoned) {
    static bool out = false;        // the player has one summoned
    static bool putBack = false;    // the workbench took it away and will return it
    const auto* tank = RE::TESForm::LookupByEditorID<RE::TESGlobal>("_00E_Phasmalist_TankMode");
    const bool atWorkbench = tank && tank->value != 0.0f;

    if (!summoned) {
        putBack = putBack || (atWorkbench && out);
        out = false;
        return;
    }
    if (atWorkbench) {
        return;
    }
    out = true;
    if (putBack) {
        putBack = false;
        return;
    }
    logger::debug("Player summoned an apparition");
    for (const auto& variant : unlockVariants({"APPARITION"})) {
        CountSummon(variant);
    }
}

// The activate event above needs the animal under the crosshair and within the game's short reach.
// This also accepts one a little farther off (a bird that will not let anyone near): the activate
// key, pressed while looking at it, counts as examining it. Which creatures are peaceful is the faction's business, as in the event above.
void EventProcessor::ExamineAnimalInView() {
    constexpr float kReach = 350.0f;        // from the player to the animal's outline, in game units
    constexpr float kSmallest = 45.0f;      // a sparrow still needs a fair target

    auto* player = RE::PlayerCharacter::GetSingleton();
    auto* camera = RE::PlayerCamera::GetSingleton();
    auto* lists = RE::ProcessLists::GetSingleton();
    auto* faction = RE::TESForm::LookupByEditorID<RE::TESFaction>("RPGUI_BestiaryAddEntryOnTalkFaction");
    if (!player || !player->Is3DLoaded() || !camera || !camera->cameraRoot || !lists || !faction) {
        logger::warn("Examine: the player, the camera, the actor list or the faction is missing");
        return;
    }

    // The look is taken twice, along the camera and along the player's own aim, because the two part
    // in third person. Either may hit.
    const auto& view = camera->cameraRoot->world;
    const float pitch = player->GetAngleX();
    const float yaw = player->GetAngleZ();
    const std::array<std::pair<RE::NiPoint3, RE::NiPoint3>, 2> looks{{
        {view.translate, {view.rotate.entry[0][1], view.rotate.entry[1][1], view.rotate.entry[2][1]}},
        {player->GetLookingAtLocation(),
         {std::sin(yaw) * std::cos(pitch), std::cos(yaw) * std::cos(pitch), -std::sin(pitch)}},
    }};

    RE::Actor* best = nullptr;
    float bestMiss = 1.0f;
    for (const auto& handle : lists->highActorHandles) {
        const auto actor = handle.get();
        if (!actor || actor.get() == player || !actor->Is3DLoaded() || !actor->IsInFaction(faction)) {
            continue;
        }
        // A cow is much longer than it is high, so its longest side sets the size of the target.
        const RE::NiPoint3 size = actor->GetBoundMax() - actor->GetBoundMin();
        const float scale = actor->GetScale();
        const float radius = std::max(kSmallest, std::max({size.x, size.y, size.z}) * 0.5f * scale);
        RE::NiPoint3 centre = actor->GetPosition();
        centre.z += size.z * 0.5f * scale;

        const float distance = centre.GetDistance(player->GetPosition()) - radius;
        if (distance > kReach) {
            continue;
        }
        float miss = 99.0f;             // below 1: the look goes through the animal
        for (const auto& [eye, ahead] : looks) {
            const RE::NiPoint3 to = centre - eye;
            const float along = to.Dot(ahead);
            if (to.Length() < radius) {
                miss = 0.0f;            // standing against it
            } else if (along > 0.0f) {
                miss = std::min(miss, (to - ahead * along).Length() / radius);
            }
        }
        bool unused = false;
        const bool dead = actor->IsDead();
        const bool hostile = actor->IsHostileToActor(player);
        const bool seen = player->HasLineOfSight(actor.get(), unused);
        logger::debug("Examine: {} at {:.0f}, target size {:.0f}, miss {:.2f}, dead {}, hostile {}, in sight {}",
                      actor->GetName(), distance, radius, miss, dead, hostile, seen);
        if (miss < bestMiss && !dead && !hostile && seen) {
            bestMiss = miss;
            best = actor.get();
        }
    }

    if (best) {
        logger::debug("Player examined {}", best->GetName());
        getBestiaryKeywords(best->GetActorBase());
    }
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::TESQuestStageEvent* event,
                                                      RE::BSTEventSource<RE::TESQuestStageEvent>*) {
    static RE::FormID WaveBreakerQuestID = 0;
    static bool initialized = false;

    if (!initialized) {
        static const std::string WaveBreakerQuestEditorID = "ccBGSSSE001_Crab_MQ4";
        auto form = RE::TESForm::LookupByEditorID(WaveBreakerQuestEditorID);
        if (form) {
            WaveBreakerQuestID = form->GetFormID();
            logger::info("Initialized WaveBreakerQuestID: {:X}", WaveBreakerQuestID);
        } else {
            logger::error("Failed to find form with EditorID: {}", WaveBreakerQuestEditorID);
        }
        initialized = true;
    }

    if (event->formID == WaveBreakerQuestID) {
        if (event->stage == 500) {
            logger::info("Player killed Emperor Crab");
            auto& data = BestiaryDataMap.try_emplace("EMPEROR CRAB", CreatureData{ 0, 0, 0, true }).first->second;
            data.kills++;
            logger::info("Incremented kill count for Emperor Crab: {}", data.kills);

            SKSE::ModCallbackEvent modEvent("IncrementCounter");
            SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
        }
    }

    return RE::BSEventNotifyControl::kContinue;
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(const RE::MenuOpenCloseEvent* event,
                                                      RE::BSTEventSource<RE::MenuOpenCloseEvent>*) {
    if (!event) {
        return RE::BSEventNotifyControl::kContinue;
    }

    if (event->opening) {
        if (event->menuName == Scaleform::BestiaryMenu::MENU_NAME) {
            auto* tasks = SKSE::GetTaskInterface();
            if (!tasks) {
                return RE::BSEventNotifyControl::kContinue;
            }

            tasks->AddUITask([] {
                auto* ui = RE::UI::GetSingleton();
                if (!ui) {
                    return;
                }

                auto menu = ui->GetMenu(Scaleform::BestiaryMenu::MENU_NAME);
                if (!menu || !menu->uiMovie) {
                    return;
                }

                RE::GFxValue page;
                if (!menu->uiMovie->GetVariable(&page, "_root.BestiaryMenu_mc") || !page.IsObject()) {
                    return;
                }

                //Screen size adaptation///////
                UpdateUltraWide(*menu->uiMovie.get());

                RE::GFxValue arg;
                arg.SetBoolean(g_isUltraWide);

                menu->uiMovie->Invoke("_root.BestiaryMenu_mc.SetWidescreen", nullptr, &arg, 1);
                ////////////////////////////////

                std::array<RE::GFxValue, 1> configArgs;
                std::array<RE::GFxValue, 1> lastEntryArgs;
                std::array<RE::GFxValue, 1> listArgs;
                std::array<RE::GFxValue, 1> gamepadArgs;
                const std::string creaturesList = GetGlobalVariableValue("RPGUI_devMode") == 1
                    ? DebugGetAllCreaturesLists()
                    : GetCreaturesLists();
                auto* input = RE::BSInputDeviceManager::GetSingleton();
                const int gamepad = input && input->IsGamepadEnabled();

                configArgs[0] = resistanceModConfig;
                lastEntryArgs[0] = lastEntry;
                listArgs[0] = creaturesList;
                gamepadArgs[0] = gamepad;

                page.Invoke("getResistanceMod", nullptr, configArgs.data(), configArgs.size());
                page.Invoke("getGamepadStatus", nullptr, gamepadArgs.data(), gamepadArgs.size());
                page.Invoke("getLastEntry", nullptr, lastEntryArgs.data(), lastEntryArgs.size());
                page.Invoke("getAllCreaturesLists", nullptr, listArgs.data(), listArgs.size());

                if (auto* message = RE::TESForm::LookupByEditorID<RE::BGSMessage>("HelpBestiaryShort")) {
                    RE::TutorialMenu::OpenMenu(message);
                }
                });
            return RE::BSEventNotifyControl::kContinue;
        } else if (event->menuName == RE::BookMenu::MENU_NAME) {
            auto book = RE::BookMenu::GetTargetForm();
            if (book) {
                auto addedVariants = getBestiaryKeywords(book);
                for (const auto& variant : addedVariants) {
                    logger::info("Player read book and added {}", variant);
                }
            }
            return RE::BSEventNotifyControl::kContinue;
        } else if (event->menuName == Scaleform::HUDWidget::MENU_NAME) {
            Scaleform::HUDWidget::SetPosition();
        } else {
            return RE::BSEventNotifyControl::kContinue;
        }
    } else if (!event->opening && event->menuName == Scaleform::HUDWidget::MENU_NAME) {
        Scaleform::HUDWidget::Show();
    }
    return RE::BSEventNotifyControl::kContinue;
}

RE::BSEventNotifyControl EventProcessor::ProcessEvent(RE::InputEvent* const* eventPtr,
                                                      RE::BSTEventSource<RE::InputEvent*>*) {
    auto* main = RE::Main::GetSingleton();
    if (!eventPtr || !*eventPtr || !main || !main->GetRuntimeData().gameActive) {
        return RE::BSEventNotifyControl::kContinue;
    }

    if (auto* ui = RE::UI::GetSingleton();
        ui && ui->IsMenuOpen(Scaleform::BestiaryMenu::MENU_NAME) &&
        !ui->IsMenuOpen(RE::TutorialMenu::MENU_NAME)) {
        for (auto* input = *eventPtr; input; input = input->next) {
            const auto* stick = input->AsThumbstickEvent();
            if (!stick || stick->GetDevice() != RE::INPUT_DEVICE::kGamepad ||
                !stick->IsRight()) {
                continue;
            }

            if (auto menu = ui->GetMenu(Scaleform::BestiaryMenu::MENU_NAME);
                menu && menu->uiMovie) {
                RE::GFxValue args[] = {
                    RE::GFxValue(static_cast<double>(stick->xValue)),
                    RE::GFxValue(static_cast<double>(stick->yValue))
                };
                menu->uiMovie->Invoke("_root.BestiaryMenu_mc.onRightStickInput", nullptr, args, 2);
            }
        }
    }

    for (auto* input = *eventPtr; input; input = input->next) {
        const auto* button = input->AsButtonEvent();
        auto* ui = RE::UI::GetSingleton();
        if (button && button->IsDown() && button->QUserEvent() == "Activate" && ui && !ui->GameIsPaused() &&
            !ui->IsMenuOpen(RE::DialogueMenu::MENU_NAME)) {
            logger::debug("Activate pressed");
            SKSE::GetTaskInterface()->AddTask([this] { ExamineAnimalInView(); });
        }
    }

    auto* event = *eventPtr;
    if (event->eventType == RE::INPUT_EVENT_TYPE::kButton) {
        auto* buttonEvent = event->AsButtonEvent(); 
        auto keyCode = buttonEvent->GetIDCode();
        if (buttonEvent->GetDevice() == RE::INPUT_DEVICE::kGamepad) {
            keyCode = SKSE::InputMap::GamepadMaskToKeycode(keyCode);
        }
        auto userEvent = RE::UserEvents::GetSingleton();
        if (buttonEvent->IsDown()) {
            auto* ui = RE::UI::GetSingleton();
            if (!ui || ui->IsMenuOpen(RE::TutorialMenu::MENU_NAME)) {
                return RE::BSEventNotifyControl::kContinue;
            }
            if (keyCode == menuHotkey) {
                if (!ui->IsMenuOpen(Scaleform::BestiaryMenu::MENU_NAME) && !ui->GameIsPaused() &&
                    !ui->IsMenuOpen(RE::DialogueMenu::MENU_NAME) && !ui->IsMenuOpen(RE::CraftingMenu::MENU_NAME)) {
                    Scaleform::BestiaryMenu::Show();
                    return RE::BSEventNotifyControl::kContinue;
                } else if (ui->IsMenuOpen(Scaleform::BestiaryMenu::MENU_NAME)) {
                    if (auto menu = ui->GetMenu(Scaleform::BestiaryMenu::MENU_NAME);
                        menu && menu->uiMovie) {
                        menu->uiMovie->Invoke("_root.BestiaryMenu_mc.CloseMenu", nullptr, nullptr, 0);
                    }
                    return RE::BSEventNotifyControl::kContinue;
                } else {
                    return RE::BSEventNotifyControl::kContinue;
                }
            }
        }
    }
    return RE::BSEventNotifyControl::kContinue;
}

std::vector<std::string> EventProcessor::getBestiaryKeywords(RE::TESBoundObject* creature) {
    std::vector<std::string> addedVariants;
    auto keywordForm = creature->As<RE::BGSKeywordForm>();
    if (keywordForm) {
        std::unordered_set<std::string> variantsToAdd;

        for (uint32_t i = 0; i < keywordForm->numKeywords; ++i) {
            RE::BGSKeyword* keyword = keywordForm->keywords[i];
            std::string kwrd = keyword->GetFormEditorID();
            if (kwrd.find("Bestiary") != std::string::npos) {
                std::string variant = kwrd.substr(8);
                std::transform(variant.begin(), variant.end(), variant.begin(), ::toupper);
                variantsToAdd.insert(variant);
            }
        }

        addedVariants = unlockVariants(variantsToAdd);
    }
    return addedVariants;
}

std::vector<std::string> EventProcessor::unlockVariants(const std::unordered_set<std::string>& variants) {
    std::vector<std::string> addedVariants;
    for (const auto& variant : variants) {
        if (!VariantMap.contains(variant)) {
            continue;
        }
        logger::debug("Found bestiary keyword: {}", variant);
        auto [insertIt, inserted] = BestiaryDataMap.emplace(variant, CreatureData{0, 0, 0, true});
        if (inserted) {
            logger::info("{} added to Bestiary with initial values", variant);
            if (enableWidget == 1) {
                DisplayEntryWithWait(variant);
            }
            CheckAndShowHint();
        } else {
            logger::debug("{} already exists in Bestiary", variant);
        }
        addedVariants.push_back(variant);
    }
    return addedVariants;
}