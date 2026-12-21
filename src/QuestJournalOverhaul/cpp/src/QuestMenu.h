#ifndef QUEST_MENU_H
#define QUEST_MENU_H

#include "PCH.h"
#include "RE/G/GFxMovieDef.h"
#include "RE/G/GFxValue.h"
#include "RE/G/GPtr.h"
#include "RE/Skyrim.h"
#include "SKSE/SKSE.h"
#include "Utility.h"

namespace Scaleform {

    extern bool knotworkStatus;
    extern bool showOnMapStatus;
    extern uint32_t questTargetID;

    class QuestMenu: RE::IMenu {
    public:
        static constexpr const char* MENU_PATH = "questjournal";
        static constexpr const char* MENU_NAME = "QuestMenu";

        QuestMenu();

        static void Register();
        static void Show();
        static void Hide(bool a_playSound = true);

        struct QuestObjective {
            std::string text;
            std::string state;
        };

        struct QuestData {
            std::string formID;
            std::string name;
            std::string type;
            std::string category;
            std::vector<Scaleform::QuestMenu::QuestObjective> objectives;
        };

        static std::vector<QuestData> GetRunningQuests();
        static std::string GetQuestCategory(RE::TESQuest* a_quest);
        static std::string GetQuestType(RE::TESQuest* a_quest);
        static std::string GetObjectiveState(RE::BGSQuestObjective* a_objective);
        //static std::string GetQuestStageLogEntry(RE::TESQuest* quest);
        static std::vector<Scaleform::QuestMenu::QuestObjective> GetQuestObjectives(RE::TESQuest* a_quest);
        static bool HasObjective(RE::TESQuest* a_quest);
        static bool HasObjectiveDisplayed(RE::TESQuest* a_quest);
        static void ThisFunctionMightOpenIt(bool a_thisCanBeTrueOrFalseButIdoNotKnowWhatThatDoes);

        static constexpr std::string_view Name();

        virtual void Accept(RE::FxDelegateHandler::CallbackProcessor* a_cbReg) override; 

        static RE::stl::owner<RE::IMenu*> Creator() { return new QuestMenu(); }

    private:
        static void PlaySound(const RE::FxDelegateArgs& a_params);
        static void ToggleQuestActive(const RE::FxDelegateArgs& a_params);
        static void RequestQuestLocation(const RE::FxDelegateArgs& a_params);
        static void ShowQuestOnMap(const RE::FxDelegateArgs& a_params);
        static void SwitchJournalTab(const RE::FxDelegateArgs& a_params);
    };

    constexpr std::string_view QuestMenu::Name() { return QuestMenu::MENU_NAME; }

}

// Enderal: QJO's JournalMenuEx ("Stay at System Page") is not built here. EnderalSE.dll
// installs the identical hook on the same JournalMenu vfuncs (0x1, 0x4) as its StayAtSystemPage patch.

#endif  // QUEST_MENU_H
