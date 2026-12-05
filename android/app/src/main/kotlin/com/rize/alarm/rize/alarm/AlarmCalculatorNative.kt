package com.rize.alarm.rize.alarm

import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import kotlin.random.Random

object AlarmCalculatorNative {

    fun nextTriggerTimeMillis(alarm: JSONObject, nowMillis: Long = System.currentTimeMillis()): Long? {
        if (!alarm.optBoolean("isEnabled", false)) return null

        val hour = alarm.optInt("hour", 7)
        val minute = alarm.optInt("minute", 0)
        val repeatDaysArr = alarm.optJSONArray("repeatDays") ?: JSONArray()
        val skipUntilMillis = if (alarm.isNull("skipUntilMillis")) null else alarm.optLong("skipUntilMillis")

        if (repeatDaysArr.length() == 0) {
            val oneTimeMillis = if (alarm.isNull("oneTimeDateMillis")) null else alarm.optLong("oneTimeDateMillis")
            if (oneTimeMillis != null && oneTimeMillis > 0) {
                val baseCal = Calendar.getInstance().apply { timeInMillis = oneTimeMillis }
                baseCal.set(Calendar.HOUR_OF_DAY, hour)
                baseCal.set(Calendar.MINUTE, minute)
                baseCal.set(Calendar.SECOND, 0)
                baseCal.set(Calendar.MILLISECOND, 0)
                if (baseCal.timeInMillis > nowMillis) return baseCal.timeInMillis
            }

            val cal = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            if (cal.timeInMillis <= nowMillis) {
                cal.add(Calendar.DAY_OF_YEAR, 1)
            }
            return cal.timeInMillis
        }

        val repeatDays = mutableSetOf<Int>()
        for (i in 0 until repeatDaysArr.length()) {
            repeatDays.add(repeatDaysArr.getInt(i))
        }

        for (offset in 0..14) {
            val cal = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                add(Calendar.DAY_OF_YEAR, offset)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val isoDay = calendarDayToIso(cal.get(Calendar.DAY_OF_WEEK))
            val candidateMillis = cal.timeInMillis
            if (repeatDays.contains(isoDay) && candidateMillis > nowMillis) {
                if (skipUntilMillis != null && candidateMillis <= skipUntilMillis) {
                    continue
                }
                return candidateMillis
            }
        }
        return null
    }

    private fun calendarDayToIso(calendarDay: Int): Int {
        return when (calendarDay) {
            Calendar.MONDAY -> 1
            Calendar.TUESDAY -> 2
            Calendar.WEDNESDAY -> 3
            Calendar.THURSDAY -> 4
            Calendar.FRIDAY -> 5
            Calendar.SATURDAY -> 6
            Calendar.SUNDAY -> 7
            else -> 1
        }
    }

    fun buildSessionChallenges(alarm: JSONObject): JSONArray {
        val randomSelection = alarm.optBoolean("randomChallengeSelection", false)
        if (randomSelection) {
            val types = listOf("math", "typing", "memory", "pattern", "slidingPuzzle", "shake")
            val chosen = types[Random.nextInt(types.size)]
            val single = JSONObject().apply {
                put("type", chosen)
                put("difficulty", "medium")
                put("count", when (chosen) {
                    "math" -> 3
                    "typing" -> 1
                    "memory" -> 3
                    "pattern" -> 3
                    "slidingPuzzle" -> 1
                    else -> 25
                })
                put("accuracyThreshold", 90)
            }
            return JSONArray().apply { put(single) }
        }

        val arr = alarm.optJSONArray("challenges") ?: JSONArray()
        val list = mutableListOf<JSONObject>()
        for (i in 0 until arr.length()) {
            arr.optJSONObject(i)?.let { list.add(it) }
        }
        if (list.isEmpty()) {
            list.add(JSONObject().apply {
                put("type", "math")
                put("difficulty", "medium")
                put("count", 3)
                put("accuracyThreshold", 90)
            })
        }
        if (alarm.optBoolean("randomizeChallengeOrder", false) && list.size > 1) {
            list.shuffle()
        }
        return JSONArray().apply { list.forEach { put(it) } }
    }
}
