package com.sparrow.expenses.util

import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.time.temporal.TemporalAdjusters

object DateUtils {
    private val isoFormatter = DateTimeFormatter.ISO_INSTANT
    private val displayDateFormatter = DateTimeFormatter.ofPattern("MMM d, yyyy")
    private val displayDateTimeFormatter = DateTimeFormatter.ofPattern("MMM d, yyyy h:mm a")
    private val monthYearFormatter = DateTimeFormatter.ofPattern("MMMM yyyy")
    private val shortDateFormatter = DateTimeFormatter.ofPattern("MMM d")

    fun parseIsoDate(isoString: String): LocalDateTime? {
        return try {
            val instant = Instant.parse(isoString)
            LocalDateTime.ofInstant(instant, ZoneId.systemDefault())
        } catch (e: Exception) {
            try {
                LocalDate.parse(isoString.take(10)).atStartOfDay()
            } catch (e: Exception) {
                null
            }
        }
    }

    fun toIsoString(date: LocalDate): String {
        return date.atStartOfDay()
            .atZone(ZoneId.systemDefault())
            .toInstant()
            .toString()
    }

    fun toIsoString(dateTime: LocalDateTime): String {
        return dateTime.atZone(ZoneId.systemDefault())
            .toInstant()
            .toString()
    }

    fun formatDisplayDate(isoString: String): String {
        val date = parseIsoDate(isoString) ?: return isoString
        return date.format(displayDateFormatter)
    }

    fun formatDisplayDateTime(isoString: String): String {
        val date = parseIsoDate(isoString) ?: return isoString
        return date.format(displayDateTimeFormatter)
    }

    fun formatMonthYear(isoString: String): String {
        val date = parseIsoDate(isoString) ?: return isoString
        return date.format(monthYearFormatter)
    }

    fun formatShortDate(isoString: String): String {
        val date = parseIsoDate(isoString) ?: return isoString
        return date.format(shortDateFormatter)
    }

    fun formatMonthYear(month: Int, year: Int): String {
        val date = LocalDate.of(year, month, 1)
        return date.format(monthYearFormatter)
    }

    fun startOfMonth(date: LocalDate = LocalDate.now()): LocalDate {
        return date.with(TemporalAdjusters.firstDayOfMonth())
    }

    fun endOfMonth(date: LocalDate = LocalDate.now()): LocalDate {
        return date.with(TemporalAdjusters.lastDayOfMonth())
    }

    fun currentMonthString(): String {
        val now = LocalDate.now()
        return "${now.year}-${now.monthValue.toString().padStart(2, '0')}"
    }

    fun isToday(isoString: String): Boolean {
        val date = parseIsoDate(isoString)?.toLocalDate() ?: return false
        return date == LocalDate.now()
    }

    fun isThisMonth(isoString: String): Boolean {
        val date = parseIsoDate(isoString)?.toLocalDate() ?: return false
        val now = LocalDate.now()
        return date.year == now.year && date.month == now.month
    }
}
