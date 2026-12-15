package com.mototax.app

import java.time.DayOfWeek
import java.time.LocalDate

/** Sample data for screenshots and the promo video (debug builds only). */
fun demoData(): AppData {
    val t = LocalDate.now()
    val days = mutableMapOf<String, Day>()
    var odo = 20000
    val pk = intArrayOf(27, 31, 24, 34, 29, 26, 33, 28, 30, 25, 32, 29, 27)
    val tips = intArrayOf(60, 0, 100, 50, 0, 80, 120, 40, 0, 70, 90, 50, 30)
    var n = 0
    for (back in 13 downTo 1) {
        val d = t.minusDays(back.toLong())
        if (d.dayOfWeek == DayOfWeek.SUNDAY) continue
        odo += 96 + (n * 37) % 45
        val items = ArrayList<Entry>()
        if (tips[n % tips.size] > 0) items.add(Entry("t$n", "bahsis", tips[n % tips.size].toDouble()))
        if (n % 3 == 0) items.add(Entry("y$n", "yemek", 150.0))
        days[d.toString()] = Day(d.toString(), pk[n % pk.size], 45.0, 0.0, items, odo)
        n++
    }
    val k = t.toString()
    days[k] = Day(k, 19, 45.0, 0.0, listOf(Entry("tt", "bahsis", 50.0), Entry("tm", "yemek", 140.0)), null)
    val log = listOf(
        MLog("l1", t.minusDays(40).toString(), odo - 2760, "yag", 650.0),
        MLog("l2", t.minusDays(70).toString(), odo - 5200, "hava", 300.0),
        MLog("l3", t.minusDays(25).toString(), odo - 1900, "balata", 450.0),
    )
    val s = Settings(setup = true, model = "pcx", rate = 45.0, daily = 0.0, fuelPrice = 47.5, cons = 2.1, fuelMode = "tahmin", startOdo = 20000)
    return AppData(s, days, log)
}
