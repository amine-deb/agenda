import clsx from "clsx";
import { format } from "date-fns";
import { Event, EventPriority } from "../types";

const priorityConfig: Record<EventPriority, { color: string; label: string }> = {
  low: { color: "bg-blue-100 text-blue-700", label: "Low" },
  medium: { color: "bg-yellow-100 text-yellow-700", label: "Medium" },
  high: { color: "bg-red-100 text-red-700", label: "High" },
};

interface EventCardProps {
  event: Event;
  onClick?: () => void;
}

export function EventCard({ event, onClick }: EventCardProps) {
  const priority = priorityConfig[event.priority];
  const startTime = format(new Date(event.start_at), "HH:mm");
  const endTime = format(new Date(event.end_at), "HH:mm");

  return (
    <div
      onClick={onClick}
      className={clsx(
        "rounded-lg p-4 backdrop-blur-sm cursor-pointer transition-all duration-200",
        "border border-opacity-20 hover:shadow-lg hover:scale-105",
        "animate-fade-in"
      )}
      style={{
        backgroundColor: event.color + "20",
        borderColor: event.color,
      }}
    >
      <div className="flex items-start justify-between gap-2">
        <div className="flex-1">
          <h3 className="font-semibold text-ink-900 truncate">{event.title}</h3>
          {!event.all_day && (
            <p className="text-sm text-ink-600 mt-1">
              {startTime} – {endTime}
            </p>
          )}
          {event.all_day && (
            <p className="text-sm text-ink-600 mt-1">All day</p>
          )}
        </div>
        <span className={clsx("text-xs px-2 py-1 rounded font-medium", priority.color)}>
          {priority.label}
        </span>
      </div>

      {event.location && (
        <p className="text-xs text-ink-500 mt-2">📍 {event.location}</p>
      )}

      {event.tags.length > 0 && (
        <div className="flex gap-1 mt-3 flex-wrap">
          {event.tags.map((tag) => (
            <span
              key={tag}
              className="text-xs bg-ink-100 text-ink-700 px-2 py-1 rounded"
            >
              #{tag}
            </span>
          ))}
        </div>
      )}

      {event.description && (
        <p className="text-sm text-ink-600 mt-2 line-clamp-2">
          {event.description}
        </p>
      )}
    </div>
  );
}
