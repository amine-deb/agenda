import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { format, startOfMonth, endOfMonth } from "date-fns";
import { eventsApi } from "../utils/api";
import { useAuthStore } from "../store/authStore";
import { EventCard } from "../components/EventCard";
import { EventForm } from "../components/EventForm";
import { Event } from "../types";
import clsx from "clsx";

export function CalendarPage() {
  const [currentMonth, setCurrentMonth] = useState(new Date());
  const [showEventForm, setShowEventForm] = useState(false);
  const [selectedEvent, setSelectedEvent] = useState<Event | undefined>();
  const [searchQuery, setSearchQuery] = useState("");
  const user = useAuthStore((s) => s.user);
  const logout = useAuthStore((s) => s.logout);

  const from = startOfMonth(currentMonth);
  const to = endOfMonth(currentMonth);

  const {
    data: eventsResponse,
    isLoading,
    refetch: refetchEvents,
  } = useQuery({
    queryKey: [
      "events",
      format(from, "yyyy-MM-dd"),
      format(to, "yyyy-MM-dd"),
      searchQuery,
    ],
    queryFn: async () => {
      const params: Record<string, string> = {
        from: from.toISOString(),
        to: to.toISOString(),
      };
      if (searchQuery) params.search = searchQuery;
      return eventsApi.list(params).then((res) => res.data);
    },
  });

  const handleCreateEvent = () => {
    setSelectedEvent(undefined);
    setShowEventForm(true);
  };

  const handleEditEvent = (event: Event) => {
    setSelectedEvent(event);
    setShowEventForm(true);
  };

  const handleFormClose = () => {
    setShowEventForm(false);
    setSelectedEvent(undefined);
  };

  const handleFormSuccess = () => {
    handleFormClose();
    refetchEvents();
  };

  const events = eventsResponse?.data || [];

  return (
    <div className="min-h-screen bg-gradient-to-br from-ink-50 via-white to-accent-50">
      {/* Header */}
      <header className="sticky top-0 z-40 bg-white/80 backdrop-blur-md border-b border-ink-100 shadow-sm">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4">
          <div className="flex items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <div className="text-3xl font-display font-bold bg-gradient-to-r from-accent to-accent-light bg-clip-text text-transparent">
                agenda
              </div>
              <span className="hidden sm:inline text-ink-500 text-sm">
                {user?.name}
              </span>
            </div>

            <div className="flex items-center gap-4">
              <button
                onClick={handleCreateEvent}
                className={clsx(
                  "px-4 py-2 rounded-lg font-semibold transition-all",
                  "bg-gradient-to-r from-accent to-accent-light text-white",
                  "hover:shadow-lg hover:scale-105 active:scale-95"
                )}
              >
                + New Event
              </button>
              <button
                onClick={logout}
                className="text-ink-600 hover:text-ink-900 font-medium text-sm"
              >
                Logout
              </button>
            </div>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Month Navigation */}
        <div className="flex items-center justify-between mb-8">
          <h2 className="text-2xl sm:text-3xl font-display font-bold text-ink-900">
            {format(currentMonth, "MMMM yyyy")}
          </h2>
          <div className="flex gap-3">
            <button
              onClick={() =>
                setCurrentMonth(
                  new Date(currentMonth.getFullYear(), currentMonth.getMonth() - 1)
                )
              }
              className={clsx(
                "px-4 py-2 rounded-lg font-medium transition-all",
                "bg-white border border-ink-200 text-ink-700",
                "hover:bg-ink-50"
              )}
            >
              ← Previous
            </button>
            <button
              onClick={() => setCurrentMonth(new Date())}
              className={clsx(
                "px-4 py-2 rounded-lg font-medium transition-all",
                "bg-white border border-ink-200 text-ink-700",
                "hover:bg-ink-50"
              )}
            >
              Today
            </button>
            <button
              onClick={() =>
                setCurrentMonth(
                  new Date(currentMonth.getFullYear(), currentMonth.getMonth() + 1)
                )
              }
              className={clsx(
                "px-4 py-2 rounded-lg font-medium transition-all",
                "bg-white border border-ink-200 text-ink-700",
                "hover:bg-ink-50"
              )}
            >
              Next →
            </button>
          </div>
        </div>

        {/* Search */}
        <div className="mb-8">
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search events..."
            className={clsx(
              "w-full px-4 py-3 rounded-lg border border-ink-200 bg-white",
              "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent",
              "transition-all duration-200 text-ink-900 placeholder-ink-400"
            )}
          />
        </div>

        {/* Events Grid */}
        <div className="space-y-4">
          {isLoading ? (
            <div className="text-center py-12">
              <div className="inline-block animate-spin">⏳</div>
              <p className="text-ink-600 mt-4">Loading events...</p>
            </div>
          ) : events.length > 0 ? (
            <div className="grid gap-4">
              {events.map((event) => (
                <div
                  key={event.id}
                  onClick={() => handleEditEvent(event)}
                  className="cursor-pointer transform transition-all duration-200 hover:scale-102"
                >
                  <EventCard event={event} />
                </div>
              ))}
            </div>
          ) : (
            <div className="text-center py-12 bg-white rounded-2xl border-2 border-dashed border-ink-200">
              <p className="text-ink-600 text-lg font-medium">
                No events{searchQuery ? " matching your search" : " this month"}
              </p>
              <button
                onClick={handleCreateEvent}
                className={clsx(
                  "mt-4 px-6 py-2 rounded-lg font-semibold transition-all",
                  "bg-gradient-to-r from-accent to-accent-light text-white",
                  "hover:shadow-lg"
                )}
              >
                Create your first event
              </button>
            </div>
          )}
        </div>
      </main>

      {/* Event Form Modal */}
      {showEventForm && (
        <EventForm
          event={selectedEvent}
          onClose={handleFormClose}
          onSuccess={handleFormSuccess}
        />
      )}
    </div>
  );
}
