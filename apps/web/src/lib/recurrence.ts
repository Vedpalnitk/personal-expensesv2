import { Recurrence } from "@/generated/prisma/client";

type RecurrenceScheduleOptions = {
  startDate: Date;
  recurrence: Recurrence;
  count?: number | null;
  endDate?: Date | null;
};

const addMonths = (date: Date, months: number) => {
  const next = new Date(date);
  const day = next.getDate();
  next.setDate(1);
  next.setMonth(next.getMonth() + months);
  const daysInMonth = new Date(next.getFullYear(), next.getMonth() + 1, 0).getDate();
  next.setDate(Math.min(day, daysInMonth));
  return next;
};

const addRecurrence = (date: Date, recurrence: Recurrence) => {
  switch (recurrence) {
    case "WEEKLY": {
      const next = new Date(date);
      next.setDate(next.getDate() + 7);
      return next;
    }
    case "MONTHLY":
      return addMonths(date, 1);
    case "QUARTERLY":
      return addMonths(date, 3);
    case "YEARLY":
      return addMonths(date, 12);
    default:
      return new Date(date);
  }
};

export const buildRecurrenceSchedule = ({
  startDate,
  recurrence,
  count,
  endDate,
}: RecurrenceScheduleOptions): Date[] => {
  const normalizedCount = Number.isFinite(count) && count && count > 0 ? Math.floor(count) : null;
  const normalizedEndDate = endDate && !Number.isNaN(endDate.getTime()) ? endDate : null;

  if (recurrence === "NONE") {
    return [new Date(startDate)];
  }

  const schedule: Date[] = [];
  const now = new Date();
  const limitByDate = normalizedEndDate ?? (normalizedCount ? null : startDate <= now ? now : startDate);
  const maxIterations = normalizedCount ?? 240;
  let current = new Date(startDate);

  for (let i = 0; i < maxIterations; i += 1) {
    if (limitByDate && current > limitByDate) break;
    schedule.push(new Date(current));
    if (normalizedCount && schedule.length >= normalizedCount) break;
    current = addRecurrence(current, recurrence);
  }

  return schedule;
};
