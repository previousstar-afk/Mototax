package com.mototax.app

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.json.JSONArray
import org.json.JSONObject
import java.text.NumberFormat
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale
import java.util.UUID
import kotlin.math.max
import kotlin.math.roundToInt

val TR: Locale = Locale("tr", "TR")

/* ---------------- models ---------------- */

data class MotorModel(val key: String, val name: String, val scooter: Boolean, val cons: Double, val oil: Int)

val MODELS = listOf(
    MotorModel("pcx", "Honda PCX 125", true, 2.1, 3000),
    MotorModel("nmax125", "Yamaha NMAX 125", true, 2.2, 3000),
    MotorModel("nmax155", "Yamaha NMAX 155", true, 2.4, 3000),
    MotorModel("dio", "Honda Dio / Activa 110", true, 2.0, 3000),
    MotorModel("sym", "SYM Jet 14 / Kymco Agility 125", true, 2.5, 2500),
    MotorModel("cnscoot", "Mondial / Kuba / RKS scooter 125", true, 2.8, 2000),
    MotorModel("cg", "Honda CG 125 / Yamaha YBR 125", false, 2.3, 2500),
    MotorModel("cb", "Honda CB 125F", false, 1.8, 2500),
    MotorModel("bajaj", "Bajaj Boxer / Pulsar 150", false, 2.5, 2500),
    MotorModel("cnvites", "Mondial / Kuba / RKS 125 (vitesli)", false, 2.8, 2000),
    MotorModel("other", "Diğer / listede yok", true, 2.5, 2500),
)

fun modelOf(k: String): MotorModel = MODELS.firstOrNull { it.key == k } ?: MODELS.last()

data class MItem(val key: String, val name: String, val def: Int, val days: Int? = null)

val ITEMS_S = listOf(
    MItem("yag", "Motor yağı", 0, 180),
    MItem("disli", "Dişli (şanzıman) yağı", 10000),
    MItem("hava", "Hava filtresi", 8000),
    MItem("buji", "Buji", 8000),
    MItem("kayis", "V-kayış ve makaralar", 18000),
    MItem("balata", "Fren balatası kontrolü", 5000),
    MItem("lastik", "Lastik kontrol / değişim", 12000),
)
val ITEMS_V = listOf(
    MItem("yag", "Motor yağı", 0, 180),
    MItem("zincir", "Zincir yağlama / gerdirme", 600),
    MItem("set", "Zincir-dişli seti", 15000),
    MItem("hava", "Hava filtresi", 6000),
    MItem("buji", "Buji", 8000),
    MItem("balata", "Fren balatası kontrolü", 5000),
    MItem("lastik", "Lastik kontrol / değişim", 12000),
)

fun itemName(k: String): String = (ITEMS_S + ITEMS_V).firstOrNull { it.key == k }?.name ?: "Bakım"

val EXP: LinkedHashMap<String, String> = linkedMapOf(
    "yemek" to "Yemek",
    "tel" to "Telefon / hat",
    "tamir" to "Tamir / parça",
    "ceza" to "Ceza / otopark",
    "diger" to "Diğer",
)

fun entryName(t: String): String = when (t) {
    "bahsis" -> "Bahşiş"
    "yakit" -> "Yakıt"
    else -> EXP[t] ?: "Masraf"
}

data class Settings(
    val setup: Boolean = false,
    val model: String = "pcx",
    val rate: Double = 0.0,
    val daily: Double = 0.0,
    val fuelPrice: Double = 0.0,
    val cons: Double = 2.1,
    val fuelMode: String = "tahmin",
    val startOdo: Int? = null,
    val iv: Map<String, Int> = emptyMap(),
)

data class Entry(val id: String, val t: String, val tl: Double)

data class Day(
    val k: String,
    val p: Int = 0,
    val r: Double = 0.0,
    val dy: Double = 0.0,
    val items: List<Entry> = emptyList(),
    val odo: Int? = null,
)

data class MLog(val id: String, val k: String, val odo: Int, val it: String, val tl: Double, val init: Boolean = false)

data class AppData(
    val s: Settings = Settings(),
    val days: Map<String, Day> = emptyMap(),
    val log: List<MLog> = emptyList(),
)

fun newId(): String = UUID.randomUUID().toString().replace("-", "").take(12)

/* ---------------- dates & numbers ---------------- */

fun today(): String = LocalDate.now().toString()
fun dateOf(k: String): LocalDate = LocalDate.parse(k)
fun addDays(k: String, n: Long): String = dateOf(k).plusDays(n).toString()

private val F_DAY = DateTimeFormatter.ofPattern("d MMMM EEEE", TR)
private val F_SHORT = DateTimeFormatter.ofPattern("d MMM", TR)
private val F_MONTH = DateTimeFormatter.ofPattern("MMMM yyyy", TR)
private val F_LIST = DateTimeFormatter.ofPattern("EEEE, d MMM", TR)
private val F_FULL = DateTimeFormatter.ofPattern("d MMM yyyy", TR)

private fun cap(s: String) = s.replaceFirstChar { it.titlecase(TR) }
fun dayTitle(k: String): String = cap(dateOf(k).format(F_DAY))
fun shortDate(d: LocalDate): String = d.format(F_SHORT)
fun monthTitle(d: LocalDate): String = cap(d.format(F_MONTH))
fun listDate(k: String): String = cap(dateOf(k).format(F_LIST))
fun fullDate(k: String): String = dateOf(k).format(F_FULL)

fun intFmt(v: Int): String = NumberFormat.getIntegerInstance(TR).format(v)

fun money(v: Double, dec: Boolean = false): String {
    val nf = NumberFormat.getNumberInstance(TR)
    nf.minimumFractionDigits = 0
    nf.maximumFractionDigits = if (dec) 2 else 0
    return nf.format(if (dec) v else v.roundToInt().toDouble()) + " ₺"
}

fun dec1(v: Double): String {
    val nf = NumberFormat.getNumberInstance(TR)
    nf.maximumFractionDigits = 1
    return nf.format(v)
}

fun parseNum(s: String): Double? {
    var t = s.trim().replace(" ", "").replace("₺", "")
    if (t.isEmpty()) return null
    if (t.contains(',')) t = t.replace(".", "").replace(',', '.')
    return t.toDoubleOrNull()
}

fun inputOf(v: Double): String =
    if (v == 0.0) "" else if (v == Math.floor(v)) v.toLong().toString() else v.toString().replace('.', ',')

/* ---------------- json (compatible with web version backups) ---------------- */

private fun JSONObject.dbl(k: String, d: Double = 0.0): Double {
    val v = optDouble(k, d)
    return if (v.isNaN()) d else v
}

private fun JSONObject.intOrNull(k: String): Int? {
    if (!has(k) || isNull(k)) return null
    val v = optDouble(k, Double.NaN)
    return if (v.isNaN()) null else v.roundToInt()
}

fun fromJson(o: JSONObject): AppData {
    val so = o.optJSONObject("settings") ?: JSONObject()
    val iv = mutableMapOf<String, Int>()
    val ivO = so.optJSONObject("iv")
    if (ivO != null) {
        for (k in ivO.keys()) {
            val v = ivO.optDouble(k, Double.NaN)
            if (!v.isNaN() && v > 0) iv[k] = v.roundToInt()
        }
    }
    val s = Settings(
        setup = so.optBoolean("setup", false),
        model = so.optString("model", "pcx"),
        rate = so.dbl("rate"),
        daily = so.dbl("daily"),
        fuelPrice = so.dbl("fuelPrice"),
        cons = so.dbl("cons", 2.1),
        fuelMode = so.optString("fuelMode", "tahmin"),
        startOdo = so.intOrNull("startOdo"),
        iv = iv,
    )
    val days = mutableMapOf<String, Day>()
    val dO = o.optJSONObject("days")
    if (dO != null) {
        for (k in dO.keys()) {
            val d = dO.optJSONObject(k) ?: continue
            val arr = d.optJSONArray("it") ?: JSONArray()
            val items = ArrayList<Entry>()
            for (i in 0 until arr.length()) {
                val e = arr.optJSONObject(i) ?: continue
                items.add(Entry(e.optString("id", newId()), e.optString("t", "diger"), e.dbl("tl")))
            }
            days[k] = Day(k, d.intOrNull("p") ?: 0, d.dbl("r"), d.dbl("dy"), items, d.intOrNull("odo"))
        }
    }
    val la = o.optJSONArray("log") ?: JSONArray()
    val log = ArrayList<MLog>()
    for (i in 0 until la.length()) {
        val l = la.optJSONObject(i) ?: continue
        log.add(MLog(l.optString("id", newId()), l.optString("k", today()), l.intOrNull("odo") ?: 0, l.optString("it", "yag"), l.dbl("tl"), l.optBoolean("init", false)))
    }
    return AppData(s, days, log)
}

fun toJson(a: AppData): JSONObject {
    val s = a.s
    val iv = JSONObject()
    for ((k, v) in s.iv) iv.put(k, v)
    val so = JSONObject()
        .put("setup", s.setup).put("model", s.model).put("rate", s.rate).put("daily", s.daily)
        .put("fuelPrice", s.fuelPrice).put("cons", s.cons).put("fuelMode", s.fuelMode)
        .put("startOdo", s.startOdo ?: JSONObject.NULL).put("iv", iv)
    val days = JSONObject()
    for ((k, d) in a.days) {
        val arr = JSONArray()
        for (e in d.items) arr.put(JSONObject().put("id", e.id).put("t", e.t).put("tl", e.tl))
        days.put(k, JSONObject().put("k", k).put("p", d.p).put("r", d.r).put("dy", d.dy).put("it", arr).put("odo", d.odo ?: JSONObject.NULL))
    }
    val log = JSONArray()
    for (l in a.log) log.put(JSONObject().put("id", l.id).put("k", l.k).put("odo", l.odo).put("it", l.it).put("tl", l.tl).put("init", l.init))
    return JSONObject().put("app", "mototax").put("v", 1).put("settings", so).put("days", days).put("log", log)
}

/* ---------------- store ---------------- */

class Store(ctx: Context) {
    private val prefs = ctx.getSharedPreferences("mototax", Context.MODE_PRIVATE)
    var data by mutableStateOf(load())
        private set

    fun hasData(): Boolean = prefs.contains("data")

    private fun load(): AppData {
        val raw = prefs.getString("data", null) ?: return AppData()
        return try { fromJson(JSONObject(raw)) } catch (e: Exception) { AppData() }
    }

    fun update(f: (AppData) -> AppData) {
        data = f(data)
        prefs.edit().putString("data", toJson(data).toString()).apply()
    }

    fun replace(d: AppData) = update { d }
}

fun AppData.withDay(k: String, f: (Day) -> Day): AppData {
    val d = days[k] ?: Day(k, 0, s.rate, s.daily)
    return copy(days = days + (k to f(d)))
}

/* ---------------- calculations ---------------- */

fun AppData.prevOdo(k: String): Int? {
    val prev = days.values.filter { it.k < k && it.odo != null }.maxByOrNull { it.k }
    return prev?.odo ?: s.startOdo
}

fun AppData.curOdo(): Int {
    var m = s.startOdo ?: 0
    for (d in days.values) d.odo?.let { m = max(m, it) }
    for (l in log) m = max(m, l.odo)
    return m
}

data class DayCalc(
    val p: Int, val r: Double, val dy: Double, val tip: Double, val km: Int,
    val fuel: Double, val fuelEst: Double, val ex: Double, val mt: Double,
    val gross: Double, val cost: Double, val net: Double, val pv: Int?, val odo: Int?, val has: Boolean,
)

fun AppData.calc(k: String): DayCalc {
    val stored = days[k]
    val d = stored ?: Day(k, 0, s.rate, s.daily)
    val p = d.p
    val dy = if (p > 0) d.dy else 0.0
    var tip = 0.0
    var fuelR = 0.0
    var ex = 0.0
    for (e in d.items) {
        when (e.t) {
            "bahsis" -> tip += e.tl
            "yakit" -> fuelR += e.tl
            else -> ex += e.tl
        }
    }
    val pv = prevOdo(k)
    val odo = d.odo
    val km = if (odo != null && pv != null) max(0, odo - pv) else 0
    val fuelEst = km * s.cons / 100.0 * s.fuelPrice
    val fuel = if (s.fuelMode == "gercek") fuelR else fuelEst
    val mt = log.filter { it.k == k }.sumOf { it.tl }
    val gross = p * d.r + dy + tip
    val cost = fuel + ex + mt
    val has = (stored != null && (p > 0 || d.items.isNotEmpty() || odo != null)) || mt > 0
    return DayCalc(p, d.r, dy, tip, km, fuel, fuelEst, ex, mt, gross, cost, gross - cost, pv, odo, has)
}

data class MStat(
    val item: MItem, val iv: Int, val base: Int, val rem: Int, val daysLeft: Int?,
    val st: Int, val pct: Float, val text: String, val next: Int,
)

fun AppData.mStatus(): List<MStat> {
    val m = modelOf(s.model)
    val co = curOdo()
    val list = if (m.scooter) ITEMS_S else ITEMS_V
    return list.map { mi ->
        val iv = max(1, s.iv[mi.key] ?: if (mi.key == "yag") m.oil else mi.def)
        val last = log.filter { l -> l.it == mi.key }.maxByOrNull { l -> l.odo }
        val base = last?.odo ?: (s.startOdo ?: 0)
        val rem = base + iv - co
        val dl: Int? = if (mi.days != null && last != null && !last.init)
            mi.days - ChronoUnit.DAYS.between(dateOf(last.k), LocalDate.now()).toInt() else null
        val lim = max(150.0, iv * 0.15)
        val st = when {
            rem <= 0 || (dl != null && dl <= 0) -> 0
            rem <= lim || (dl != null && dl <= 14) -> 1
            else -> 2
        }
        val pct = ((co - base).toFloat() / iv).coerceIn(0f, 1f)
        val text = if (st == 0) {
            if (rem <= 0) "Zamanı geldi, ${intFmt(-rem)} km geçti" else "6 aylık süresi doldu"
        } else {
            "${intFmt(rem)} km kaldı" + (if (dl != null && dl <= 30) ", $dl gün" else "")
        }
        MStat(mi, iv, base, rem, dl, st, pct, text, base + iv)
    }
}

fun periodRange(mode: Int, off: Int): Pair<LocalDate, LocalDate> {
    val t = LocalDate.now()
    return if (mode == 0) {
        val s = t.minusDays((t.dayOfWeek.value - 1).toLong()).plusWeeks(off.toLong())
        s to s.plusDays(6)
    } else {
        val s = t.withDayOfMonth(1).plusMonths(off.toLong())
        s to s.plusMonths(1).minusDays(1)
    }
}
