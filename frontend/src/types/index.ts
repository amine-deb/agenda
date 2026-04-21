export interface User {
  id: string;
  name: string;
  email: string;
  avatar_url: string;
  created_at: string;
  updated_at: string;
}

export interface AuthResponse {
  token: string;
  user: User;
}

export type EventPriority = "low" | "medium" | "high";
export type RecurrenceRule = "none" | "daily" | "weekly" | "monthly" | "yearly";

export interface Event {
  id: string;
  user_id: string;
  title: string;
  description: string;
  location: string;
  color: string;
  priority: EventPriority;
  start_at: string;
  end_at: string;
  all_day: boolean;
  recurrence: RecurrenceRule;
  recurrence_end?: string;
  reminder_min: number;
  tags: string[];
  created_at: string;
  updated_at: string;
}

export interface CreateEventRequest {
  title: string;
  description: string;
  location: string;
  color: string;
  priority: EventPriority;
  start_at: string;
  end_at: string;
  all_day: boolean;
  recurrence: RecurrenceRule;
  recurrence_end?: string;
  reminder_min: number;
  tags: string[];
}

export interface UpdateEventRequest extends Partial<CreateEventRequest> {}

export interface PaginatedResponse<T> {
  data: T[];
  page: number;
  limit: number;
  total: number;
  total_pages: number;
}
