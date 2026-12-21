#ifndef EVENT_PROCESSOR_H
#define EVENT_PROCESSOR_H

#include <unordered_map>

#include "RE/Skyrim.h"
#include "SKSE/SKSE.h"

class EventProcessor : public RE::BSTEventSink<RE::InputEvent*>,
                       public RE::BSTEventSink<RE::MenuOpenCloseEvent> {
public:
    static EventProcessor* GetSingleton() {
        static EventProcessor instance;
        return &instance;
    }

    RE::BSEventNotifyControl ProcessEvent(RE::InputEvent* const* eventPtr,
                                          RE::BSTEventSource<RE::InputEvent*>*) override;
    RE::BSEventNotifyControl ProcessEvent(const RE::MenuOpenCloseEvent* event,
                                          RE::BSTEventSource<RE::MenuOpenCloseEvent>*) override;
};

void GetInGameDate();
// Copies QJO's menu state (last quest shown, viewed quests, hide-completed) out of its movie before it closes.
void SaveQuestMenuState();
// The journal tab QJO's menu handed over to (1 General Stats, 2 System), or -1 for none.
extern int pendingJournalTab;

#endif  // EVENT_PROCESSOR_H
