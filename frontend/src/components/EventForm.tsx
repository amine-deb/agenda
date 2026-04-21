import { useState } from "react";
import { useMutation } from "@tanstack/react-query";
import { eventsApi } from "../utils/api";
import { Event, CreateEventRequest } from "../types";
import clsx from "clsx";

interface EventFormProps {
  event?: Event;
  onClose: () => void;
  onSuccess: () => void;
}

const priorityOptions = [
  { value: "low", label: "Low" },
  { value: "medium", label: "Medium" },
  { value: "high", label: "High" },
];

const recurrenceOptions = [
  { value: "none", label: "No recurrence" },
  { value: "daily", label: "Daily" },
  { value: "weekly", label: "Weekly" },
  { value: "monthly", label: "Monthly" },
  { value: "yearly", label: "Yearly" },
];

export function EventForm({ event, onClose, onSuccess }: EventFormProps) {
  const isEditing = !!event;

  const [formData, setFormData] = useState<CreateEventRequest>({
    title: event?.title || "",
    description: event?.description || "",
    location: event?.location || "",
    color: event?.color || "#7c3aed",
    priority: event?.priority || "medium",
    start_at: event?.start_at || new Date().toISOString().split("T")[0] + "T09:00",
    end_at: event?.end_at || new Date().toISOString().split("T")[0] + "T10:00",
    all_day: event?.all_day || false,
    recurrence: event?.recurrence || "none",
    recurrence_end: event?.recurrence_end,
    reminder_min: event?.reminder_min || 15,
    tags: event?.tags || [],
  });

  const [tagInput, setTagInput] = useState("");

  const createMutation = useMutation({
    mutationFn: () => eventsApi.create(formData),
    onSuccess,
    onError: () => alert("Failed to create event"),
  });

  const updateMutation = useMutation({
    mutationFn: () => eventsApi.update(event!.id, formData),
    onSuccess,
    onError: () => alert("Failed to update event"),
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (isEditing) {
      updateMutation.mutate();
    } else {
      createMutation.mutate();
    }
  };

  const addTag = () => {
    if (tagInput.trim() && !formData.tags.includes(tagInput.trim())) {
      setFormData({
        ...formData,
        tags: [...formData.tags, tagInput.trim()],
      });
      setTagInput("");
    }
  };

  const removeTag = (tag: string) => {
    setFormData({
      ...formData,
      tags: formData.tags.filter((t) => t !== tag),
    });
  };

  const isPending = createMutation.isPending || updateMutation.isPending;

  return (
    <div className="fixed inset-0 bg-black/50 flex items-center justify-center p-4 z-50 animate-fade-in">
      <div className="bg-white rounded-2xl w-full max-w-2xl max-h-[90vh] overflow-y-auto shadow-2xl animate-scale-in">
        <div className="sticky top-0 bg-gradient-to-r from-accent to-accent-light px-6 py-4 flex items-center justify-between border-b border-accent-light/20">
          <h2 className="text-2xl font-display font-bold text-white">
            {isEditing ? "Edit Event" : "New Event"}
          </h2>
          <button
            onClick={onClose}
            className="text-white/80 hover:text-white text-2xl"
          >
            ×
          </button>
        </div>

        <form onSubmit={handleSubmit} className="p-6 space-y-5">
          {/* Title */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Event Title *
            </label>
            <input
              type="text"
              required
              value={formData.title}
              onChange={(e) =>
                setFormData({ ...formData, title: e.target.value })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
              placeholder="Morning standup"
            />
          </div>

          {/* Description */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Description
            </label>
            <textarea
              value={formData.description}
              onChange={(e) =>
                setFormData({ ...formData, description: e.target.value })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50 resize-none h-24",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
              placeholder="Add details..."
            />
          </div>

          {/* Location */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Location
            </label>
            <input
              type="text"
              value={formData.location}
              onChange={(e) =>
                setFormData({ ...formData, location: e.target.value })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
              placeholder="Room 304, or Zoom link"
            />
          </div>

          {/* Date & Time */}
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-ink-700 mb-2">
                Start *
              </label>
              <input
                type={formData.all_day ? "date" : "datetime-local"}
                required
                value={
                  formData.all_day
                    ? formData.start_at.split("T")[0]
                    : formData.start_at
                }
                onChange={(e) =>
                  setFormData({
                    ...formData,
                    start_at: e.target.value,
                  })
                }
                className={clsx(
                  "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                  "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
                )}
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-ink-700 mb-2">
                End *
              </label>
              <input
                type={formData.all_day ? "date" : "datetime-local"}
                required
                value={
                  formData.all_day
                    ? formData.end_at.split("T")[0]
                    : formData.end_at
                }
                onChange={(e) =>
                  setFormData({
                    ...formData,
                    end_at: e.target.value,
                  })
                }
                className={clsx(
                  "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                  "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
                )}
              />
            </div>
          </div>

          {/* All Day Checkbox */}
          <label className="flex items-center gap-3 cursor-pointer">
            <input
              type="checkbox"
              checked={formData.all_day}
              onChange={(e) =>
                setFormData({ ...formData, all_day: e.target.checked })
              }
              className="w-5 h-5 rounded accent-accent"
            />
            <span className="text-ink-700 font-medium">All-day event</span>
          </label>

          {/* Priority */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Priority
            </label>
            <select
              value={formData.priority}
              onChange={(e) =>
                setFormData({
                  ...formData,
                  priority: e.target.value as any,
                })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
            >
              {priorityOptions.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </div>

          {/* Recurrence */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Recurrence
            </label>
            <select
              value={formData.recurrence}
              onChange={(e) =>
                setFormData({
                  ...formData,
                  recurrence: e.target.value as any,
                })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
            >
              {recurrenceOptions.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </div>

          {/* Reminder */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Reminder (minutes before)
            </label>
            <input
              type="number"
              min="0"
              value={formData.reminder_min}
              onChange={(e) =>
                setFormData({ ...formData, reminder_min: parseInt(e.target.value) })
              }
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
              )}
            />
          </div>

          {/* Tags */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Tags
            </label>
            <div className="flex gap-2 mb-2">
              <input
                type="text"
                value={tagInput}
                onChange={(e) => setTagInput(e.target.value)}
                onKeyPress={(e) => {
                  if (e.key === "Enter") {
                    e.preventDefault();
                    addTag();
                  }
                }}
                placeholder="Add a tag..."
                className={clsx(
                  "flex-1 px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                  "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent"
                )}
              />
              <button
                type="button"
                onClick={addTag}
                className={clsx(
                  "px-4 py-3 rounded-lg font-medium transition-all",
                  "bg-accent text-white hover:bg-accent-dark"
                )}
              >
                Add
              </button>
            </div>
            {formData.tags.length > 0 && (
              <div className="flex gap-2 flex-wrap">
                {formData.tags.map((tag) => (
                  <span
                    key={tag}
                    className="bg-ink-100 text-ink-700 px-3 py-1 rounded-full text-sm flex items-center gap-2"
                  >
                    #{tag}
                    <button
                      type="button"
                      onClick={() => removeTag(tag)}
                      className="hover:text-red-600"
                    >
                      ×
                    </button>
                  </span>
                ))}
              </div>
            )}
          </div>

          {/* Color Picker */}
          <div>
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Color
            </label>
            <div className="flex gap-3">
              {[
                "#7c3aed",
                "#3b82f6",
                "#10b981",
                "#f59e0b",
                "#f43f5e",
                "#8b5cf6",
              ].map((color) => (
                <button
                  key={color}
                  type="button"
                  onClick={() => setFormData({ ...formData, color })}
                  className={clsx(
                    "w-8 h-8 rounded-full transition-all",
                    formData.color === color && "ring-2 ring-offset-2 ring-ink-400"
                  )}
                  style={{ backgroundColor: color }}
                />
              ))}
            </div>
          </div>

          {/* Actions */}
          <div className="flex gap-3 pt-4 border-t border-ink-200">
            <button
              type="button"
              onClick={onClose}
              className={clsx(
                "flex-1 py-3 rounded-lg font-medium transition-all",
                "border border-ink-200 text-ink-700 hover:bg-ink-50"
              )}
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isPending}
              className={clsx(
                "flex-1 py-3 rounded-lg font-medium transition-all",
                "bg-gradient-to-r from-accent to-accent-light text-white",
                "hover:shadow-lg disabled:opacity-70"
              )}
            >
              {isPending ? "Saving…" : isEditing ? "Update Event" : "Create Event"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
