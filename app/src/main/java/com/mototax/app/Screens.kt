@file:OptIn(ExperimentalMaterial3Api::class)

package com.mototax.app

import android.widget.Toast
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

/* ================= TODAY ================= */

@Composable
fun TodayScreen(
    store: Store,
    cur: String,
    setCur: (String) -> Unit,
    goTab: (Int) -> Unit,
    openSheet: (SheetReq) -> Unit,
) {
    val data = store.data
    val c = data.calc(cur)
    val day = data.days[cur]
    val isT = cur == today()
    val focus = LocalFocusManager.current
    val kb = LocalSoftwareKeyboardController.current
    val haptic = LocalHapticFeedback.current
    val gercek = data.s.fuelMode == "gercek"

    fun changePk(delta: Int) {
        if (delta < 0 && c.p <= 0) return
        store.update { a -> a.withDay(cur) { d -> d.copy(p = max(0, d.p + delta)) } }
        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
    }

    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        Hero {
            val back: (() -> Unit)? = if (!isT) ({ setCur(today()) }) else null
            val next: (() -> Unit)? = if (!isT) ({ setCur(addDays(cur, 1)) }) else null
            DateNav(dayTitle(cur), if (isT) "Bugün" else null, back, "Bugüne dön", { setCur(addDays(cur, -1)) }, next)
            Gap(14)
            Text("Net kazanç", color = C.OnDarkMute, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
            BigMoney(c.net)
            Gap(14)
            Box(Modifier.fillMaxWidth().height(1.dp).background(Color(0x1FFFFFFF)))
            Row(Modifier.fillMaxWidth().padding(top = 12.dp)) {
                Stat("Gelir", money(c.gross), Modifier.weight(1f))
                Box(Modifier.width(1.dp).height(44.dp).background(Color(0x1FFFFFFF)))
                Stat("Gider", money(c.cost), Modifier.weight(1f).padding(start = 12.dp))
                Box(Modifier.width(1.dp).height(44.dp).background(Color(0x1FFFFFFF)))
                Stat("Yol", "${intFmt(c.km)} km", Modifier.weight(1f).padding(start = 12.dp))
            }
        }

        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            if (isT) {
                data.mStatus().filter { it.st < 2 }.sortedBy { it.st }.forEach { w -> WarnRow(w) { goTab(2) } }
            }

            // package counter
            Panel {
                val hop = remember { Animatable(1f) }
                LaunchedEffect(c.p) { hop.snapTo(0f); hop.animateTo(1f, tween(480)) }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        AnimatedContent(
                            targetState = c.p,
                            transitionSpec = {
                                if (targetState > initialState)
                                    (slideInVertically { h -> h } + fadeIn()).togetherWith(slideOutVertically { h -> -h } + fadeOut())
                                else
                                    (slideInVertically { h -> -h } + fadeIn()).togetherWith(slideOutVertically { h -> h } + fadeOut())
                            },
                            label = "pk",
                        ) { n ->
                            Text("$n", fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 72.sp, lineHeight = 74.sp)
                        }
                        Text("paket teslim edildi", color = C.Mute, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                    }
                    Box(
                        Modifier.size(52.dp).clip(CircleShape).background(C.Bg).border(1.dp, C.Line, CircleShape)
                            .clickable(enabled = c.p > 0) { changePk(-1) },
                        contentAlignment = Alignment.Center,
                    ) { LineIcon("minus", if (c.p > 0) C.Ink else C.Line) }
                }
                Gap(14)
                Btn(
                    "Paket ekle", { changePk(1) }, Modifier.fillMaxWidth(), kind = 1, height = 74.dp, fontSize = 26.sp, condensed = true,
                    icon = { LineIcon("box", C.Ink, size = 28.dp, t = hop.value) },
                )
                Gap(10)
                if (c.r > 0) {
                    Text(
                        "${c.p} paket × ${money(c.r, true)} = ${money(c.p * c.r)}" + (if (c.dy > 0) ", günlük sabit ${money(c.dy)}" else ""),
                        color = C.Mute, fontSize = 15.sp,
                    )
                } else {
                    Text("Paket ücreti girilmemiş. Ayarlar'dan gir.", color = C.Mute, fontSize = 15.sp,
                        modifier = Modifier.clickable { goTab(3) })
                }
            }

            // quick entries
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Tile("coin", "Bahşiş", Modifier.weight(1f)) { openSheet(SheetReq("bahsis")) }
                if (gercek) Tile("fuel", "Yakıt", Modifier.weight(1f)) { openSheet(SheetReq("yakit")) }
                Tile("rcpt", "Masraf", Modifier.weight(1f)) { openSheet(SheetReq("masraf")) }
            }

            // end-of-day odometer
            Panel {
                var odoTxt by remember(cur, day?.odo) { mutableStateOf(day?.odo?.toString() ?: "") }
                var odoErr by remember(cur) { mutableStateOf<String?>(null) }
                fun saveOdo() {
                    val t = odoTxt.trim()
                    if (t.isEmpty()) {
                        store.update { a -> a.withDay(cur) { d -> d.copy(odo = null) } }
                        odoErr = null
                    } else {
                        val v = parseNum(t)
                        val pv = c.pv
                        if (v == null || v < 0) {
                            odoErr = "Geçerli bir kilometre gir."
                        } else if (pv != null && v < pv) {
                            odoErr = "Önceki kayıt ${intFmt(pv)} km, bundan küçük olamaz."
                        } else {
                            store.update { a -> a.withDay(cur) { d -> d.copy(odo = v.roundToInt()) } }
                            odoErr = null
                        }
                    }
                    focus.clearFocus()
                    kb?.hide()
                }
                PanelTitle("Gün sonu kilometresi")
                Row(verticalAlignment = Alignment.CenterVertically) {
                    NumField(
                        odoTxt, { odoTxt = it }, "km", Modifier.weight(1f),
                        placeholder = c.pv?.let { intFmt(it) } ?: "24500", decimal = false, onDone = { saveOdo() },
                    )
                    Spacer(Modifier.width(10.dp))
                    Btn("Kaydet", { saveOdo() }, height = 56.dp)
                }
                val kmText = when {
                    c.km > 0 -> "Bugün ${intFmt(c.km)} km yol, yakıtı yaklaşık ${money(c.fuelEst)}."
                    c.pv == null -> "Gün sonunda göstergedeki kilometreyi yaz, günlük yol ve yakıt hesaplansın."
                    else -> "Önceki kayıt ${intFmt(c.pv)} km."
                }
                HintText(odoErr ?: kmText, if (odoErr != null) C.Red else C.Mute)
            }

            // records
            Panel {
                PanelTitle("Günün kayıtları")
                val items = day?.items?.reversed() ?: emptyList()
                val mt = data.log.filter { it.k == cur && it.tl > 0 }
                if (items.isEmpty() && mt.isEmpty()) {
                    Text("Bahşiş ya da masraf eklediğinde burada görünür.", color = C.Mute, fontSize = 15.sp)
                }
                items.forEachIndexed { i, e ->
                    if (i > 0) Hairline()
                    val icon = when (e.t) { "bahsis" -> "coin"; "yakit" -> "fuel"; else -> "rcpt" }
                    RecordRow(icon, entryName(e.t), null, (if (e.t == "bahsis") "+" else "−") + money(e.tl, true), {
                        store.update { a -> a.withDay(cur) { d -> d.copy(items = d.items.filter { x -> x.id != e.id }) } }
                    })
                }
                mt.forEachIndexed { i, l ->
                    if (i > 0 || items.isNotEmpty()) Hairline()
                    RecordRow("wrench", itemName(l.it), "Bakım", "−" + money(l.tl, true), null)
                }
            }
            Gap(4)
        }
    }
}

@Composable
fun WarnRow(w: MStat, onClick: () -> Unit) {
    val due = w.st == 0
    val fg = if (due) Color.White else C.Ink
    val pulse = rememberInfiniteTransition(label = "pulse")
    val sc by pulse.animateFloat(1f, if (due) 1.18f else 1.08f, infiniteRepeatable(tween(650), RepeatMode.Reverse), label = "ps")
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(if (due) C.Red else C.Amber).clickable { onClick() }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        LineIcon("wrench", fg, Modifier.scale(sc), size = 22.dp)
        Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
            Text(w.item.name, color = fg, fontWeight = FontWeight.Bold)
            Text(w.text, color = fg, fontSize = 14.sp)
        }
        LineIcon("chev", fg, size = 18.dp)
    }
}

@Composable
fun Tile(icon: String, label: String, modifier: Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Column(
        modifier.clip(shape).background(C.Card).border(1.dp, C.Line, shape).clickable { onClick() }.padding(vertical = 14.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        LineIcon(icon, C.Ink, size = 24.dp)
        Gap(6)
        Text(label, fontWeight = FontWeight.Bold, fontSize = 15.sp)
    }
}

/* ================= REPORT ================= */

@Composable
fun ReportScreen(store: Store, startMonthly: Boolean = false, openDay: (String) -> Unit) {
    var mode by rememberSaveable { mutableIntStateOf(if (startMonthly) 1 else 0) }
    var off by rememberSaveable { mutableIntStateOf(0) }
    val data = store.data
    val (s, e) = periodRange(mode, off)
    val keys = generateSequence(s) { it.plusDays(1) }.takeWhile { !it.isAfter(e) }.map { it.toString() }.toList()
    val rows = keys.map { it to data.calc(it) }
    var p = 0; var gross = 0.0; var net = 0.0; var km = 0; var fuel = 0.0; var ex = 0.0; var tip = 0.0; var wd = 0
    for ((_, r) in rows) {
        p += r.p; gross += r.gross; net += r.net; km += r.km; fuel += r.fuel; ex += r.ex + r.mt; tip += r.tip
        if (r.p > 0) wd++
    }
    val label = if (mode == 0) "${shortDate(s)} – ${shortDate(e)}" else monthTitle(s)
    val wn = listOf("Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz")
    val tIdx = keys.indexOf(today())

    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        Hero {
            Segmented(listOf("Haftalık", "Aylık"), mode) { mode = it; off = 0 }
            Gap(14)
            val back: (() -> Unit)? = if (off != 0) ({ off = 0 }) else null
            val next: (() -> Unit)? = if (off < 0) ({ off += 1 }) else null
            DateNav(label, if (mode == 0) "Bu hafta" else "Bu ay", back, "Bu döneme dön", { off -= 1 }, next)
            Gap(14)
            Text("Net kazanç", color = C.OnDarkMute, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
            BigMoney(net)
            Gap(12)
            Bars(rows.map { it.second.net }, tIdx, "$mode/$off")
            Gap(6)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                keys.forEachIndexed { i, _ ->
                    val t = if (mode == 0) wn[i] else if (i == 0 || (i + 1) % 5 == 0) "${i + 1}" else ""
                    Text(t, color = C.OnDarkMute, fontSize = 12.sp, maxLines = 1, softWrap = false,
                        modifier = Modifier.weight(1f), textAlign = androidx.compose.ui.text.style.TextAlign.Center)
                }
            }
        }
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Panel {
                PanelTitle("Özet")
                val kv = listOf(
                    "Gelir" to money(gross),
                    "Bahşiş" to money(tip),
                    "Paket" to intFmt(p),
                    "Çalışılan gün" to "$wd",
                    "Günde ortalama paket" to (if (wd > 0) dec1(p.toDouble() / wd) else "0"),
                    "Paket başına net" to (if (p > 0) money(net / p, true) else "—"),
                    "Yol" to "${intFmt(km)} km",
                    (if (data.s.fuelMode == "tahmin") "Yakıt (tahmini)" else "Yakıt") to money(fuel),
                    "Masraf ve bakım" to money(ex),
                )
                kv.forEachIndexed { i, (k, v) ->
                    if (i > 0) Hairline()
                    Row(Modifier.fillMaxWidth().padding(vertical = 9.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(k, color = C.Mute, modifier = Modifier.weight(1f))
                        Text(v, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 21.sp)
                    }
                }
            }
            Panel {
                PanelTitle("Günler") { Text("Dokun, o günü aç", color = C.Mute, fontSize = 14.sp) }
                val list = rows.filter { it.second.has }.reversed()
                if (list.isEmpty()) Text("Bu dönemde kayıt yok.", color = C.Mute, fontSize = 15.sp)
                list.forEachIndexed { i, (k, r) ->
                    if (i > 0) Hairline()
                    RecordRow(
                        "box", listDate(k), "${r.p} paket" + (if (r.km > 0) ", ${intFmt(r.km)} km" else ""),
                        money(r.net), null, onClick = { openDay(k) },
                    )
                }
            }
            Gap(4)
        }
    }
}

@Composable
fun Bars(values: List<Double>, todayIdx: Int, periodKey: String) {
    val mx = max(1.0, values.maxOfOrNull { abs(it) } ?: 1.0)
    key(periodKey) {
        Row(
            Modifier.fillMaxWidth().height(110.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp),
            verticalAlignment = Alignment.Bottom,
        ) {
            values.forEachIndexed { i, v ->
                val target = (if (v == 0.0) 0.0 else max(0.03, abs(v) / mx)).toFloat().coerceIn(0f, 1f)
                val a = remember { Animatable(0f) }
                LaunchedEffect(target) { a.animateTo(target, tween(520, delayMillis = i * 26, easing = FastOutSlowInEasing)) }
                val col = when {
                    i == todayIdx -> C.Amber
                    v < 0 -> C.RedSoft
                    else -> C.BarIdle
                }
                Box(
                    Modifier.weight(1f).fillMaxHeight(a.value.coerceIn(0f, 1f))
                        .clip(RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp, bottomStart = 1.dp, bottomEnd = 1.dp))
                        .background(col)
                )
            }
        }
    }
}

/* ================= MOTOR ================= */

@Composable
fun MotorScreen(store: Store, openSheet: (SheetReq) -> Unit) {
    var edit by rememberSaveable { mutableStateOf(false) }
    val data = store.data
    val m = modelOf(data.s.model)
    val ms = data.mStatus().sortedWith(compareBy<MStat>({ it.st }, { it.rem }))
    val hist = data.log.sortedWith(compareByDescending<MLog>({ it.k }).thenByDescending { it.odo }).take(15)

    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        Hero {
            Text(m.name, color = C.OnDarkMute, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
            Gap(10)
            Odometer(data.curOdo())
            Gap(14)
            Text(
                "Ortalama tüketim ${dec1(data.s.cons)} L/100 km. Kilometre, Bugün ekranındaki gün sonu kaydından güncellenir.",
                color = C.OnDarkMute, fontSize = 14.sp, lineHeight = 19.sp,
            )
        }
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Panel {
                PanelTitle("Bakım takvimi") {
                    Text(
                        if (edit) "Bitti" else "Aralıkları düzenle", fontWeight = FontWeight.Bold, fontSize = 14.sp,
                        textDecoration = TextDecoration.Underline,
                        modifier = Modifier.clip(RoundedCornerShape(6.dp)).clickable { edit = !edit }.padding(4.dp),
                    )
                }
                ms.forEachIndexed { i, x ->
                    if (i > 0) Hairline()
                    MaintRow(x, edit, i, { openSheet(SheetReq("mdone", x.item.key)) }) { v ->
                        store.update { a -> a.copy(s = a.s.copy(iv = a.s.iv + (x.item.key to v))) }
                    }
                }
                if (edit) {
                    Btn("Varsayılan aralıklara dön", { store.update { a -> a.copy(s = a.s.copy(iv = emptyMap())) } },
                        Modifier.fillMaxWidth().padding(top = 12.dp), kind = 2)
                }
                HintText("Aralıklar yoğun şehir içi kurye kullanımı için tahmini değerlerdir. Kılavuzun ya da ustan farklı diyorsa kendi değerini gir.")
            }
            Panel {
                PanelTitle("Bakım geçmişi")
                if (hist.isEmpty()) Text("Bir bakım yaptığında yukarıdan “Yapıldı”ya bas, burada listelensin.", color = C.Mute, fontSize = 15.sp)
                hist.forEachIndexed { i, l ->
                    if (i > 0) Hairline()
                    RecordRow(
                        "wrench", itemName(l.it),
                        (if (l.init) "Kurulumda girildi" else fullDate(l.k)) + ", ${intFmt(l.odo)} km",
                        if (l.tl > 0) money(l.tl) else "",
                        { store.update { a -> a.copy(log = a.log.filter { q -> q.id != l.id }) } },
                    )
                }
            }
            Gap(4)
        }
    }
}

@Composable
fun MaintRow(x: MStat, edit: Boolean, idx: Int, onDone: () -> Unit, onIv: (Int) -> Unit) {
    val stColor = when (x.st) { 0 -> C.Red; 1 -> C.AmberText; else -> C.Mute }
    val fill = when (x.st) { 0 -> C.Red; 1 -> C.Amber; else -> C.Mute }
    Column(Modifier.padding(vertical = 12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(x.item.name, fontWeight = FontWeight.Bold)
                Text(x.text, color = stColor, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
            }
            Btn("Yapıldı", onDone, kind = if (x.st == 0) 3 else 2, height = 42.dp, fontSize = 14.sp)
        }
        Gap(10)
        Gauge((x.pct * 10).roundToInt(), fill, idx * 90)
        if (edit) {
            var t by remember(x.item.key) { mutableStateOf(x.iv.toString()) }
            Row(Modifier.padding(top = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("Her", color = C.Mute, modifier = Modifier.padding(end = 10.dp))
                NumField(t, { nv -> t = nv; parseNum(nv)?.let { v -> if (v > 0) onIv(v.roundToInt()) } }, "km", Modifier.weight(1f), decimal = false)
            }
        } else {
            Row(Modifier.fillMaxWidth().padding(top = 6.dp)) {
                Text("Son ${intFmt(x.base)} km", color = C.Mute, fontSize = 13.sp, modifier = Modifier.weight(1f))
                Text("Sıradaki ${intFmt(x.next)} km" + (if (x.item.days != null) " ya da 6 ay" else ""), color = C.Mute, fontSize = 13.sp)
            }
        }
    }
}

/* ================= SETTINGS ================= */

@Composable
fun SettingsScreen(store: Store) {
    val data = store.data
    val s = data.s
    val ctx = LocalContext.current
    val clip = LocalClipboardManager.current
    var showImport by remember { mutableStateOf(false) }
    var impTxt by remember { mutableStateOf("") }
    var impErr by remember { mutableStateOf<String?>(null) }
    var resetArm by remember { mutableStateOf(false) }
    fun setS(f: (Settings) -> Settings) = store.update { a -> a.copy(s = f(a.s)) }

    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        Hero {
            Text("Ayarlar", color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 44.sp, lineHeight = 46.sp)
            Text("Değişiklikler anında kaydedilir.", color = C.OnDarkMute)
        }
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            GroupLabel("Kazanç")
            Panel {
                SField("Paket başı ücret", s.rate, "₺") { v ->
                    store.update { a ->
                        val nd = a.copy(s = a.s.copy(rate = v))
                        if (nd.days[today()] != null) nd.withDay(today()) { d -> d.copy(r = v) } else nd
                    }
                }
                Gap(14)
                SField("Günlük sabit ücret", s.daily, "₺", hint = "Paket taşıdığın günlere eklenir. Yoksa boş bırak.") { v ->
                    store.update { a ->
                        val nd = a.copy(s = a.s.copy(daily = v))
                        if (nd.days[today()] != null) nd.withDay(today()) { d -> d.copy(dy = v) } else nd
                    }
                }
                HintText("Yeni ücret bugünden itibaren geçerli olur, eski günler kendi ücretiyle kalır.")
            }
            GroupLabel("Motor ve yakıt")
            Panel {
                FieldLabel("Motor modeli")
                ModelPicker(s.model) { k -> setS { it.copy(model = k, cons = modelOf(k).cons, iv = emptyMap()) } }
                HintText("Model değişince tüketim ve bakım aralıkları o modele göre ayarlanır.")
                Gap(14)
                SField("Benzin litre fiyatı", s.fuelPrice, "₺") { v -> setS { it.copy(fuelPrice = v) } }
                Gap(14)
                SField("Ortalama tüketim", s.cons, "L/100 km", hint = "Tahmini değer. Kendi motorunun tüketimini biliyorsan onu yaz.", resetKey = s.model) { v ->
                    setS { it.copy(cons = v) }
                }
                Gap(14)
                FieldLabel("Yakıt masrafı")
                RadioOpt(s.fuelMode == "tahmin", "Kilometreye göre hesapla", "Gün sonu kilometresini girersin, yakıt tutarı otomatik çıkar.") {
                    setS { it.copy(fuelMode = "tahmin") }
                }
                Gap(8)
                RadioOpt(s.fuelMode == "gercek", "Aldığım yakıtı gireceğim", "Her dolumda Yakıt'a basıp ödediğin tutarı yazarsın.") {
                    setS { it.copy(fuelMode = "gercek") }
                }
            }
            GroupLabel("Yedek")
            Panel {
                Text("Verilerin bu telefonda saklanıyor. Telefon değiştirirken ya da uygulamayı silmeden önce yedek al.", color = C.Mute, fontSize = 14.sp, lineHeight = 19.sp)
                Gap(12)
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Btn("Yedeği kopyala", {
                        clip.setText(AnnotatedString(toJson(data).toString()))
                        Toast.makeText(ctx, "Yedek kopyalandı. Kendine mesaj olarak gönderip sakla.", Toast.LENGTH_LONG).show()
                    }, Modifier.weight(1f), kind = 2, fontSize = 15.sp)
                    Btn("Yedeği yükle", { showImport = !showImport; impErr = null }, Modifier.weight(1f), kind = 2, fontSize = 15.sp)
                }
                AnimatedVisibility(visible = showImport) {
                    Column(Modifier.padding(top = 12.dp)) {
                        Text("Kopyaladığın yedek metnini yapıştır. Şu anki verilerin yerine geçer.", color = C.Mute, fontSize = 14.sp)
                        Gap(8)
                        val shape = RoundedCornerShape(12.dp)
                        BasicTextField(
                            value = impTxt, onValueChange = { impTxt = it },
                            textStyle = TextStyle(fontSize = 13.sp, fontFamily = FontFamily.Monospace, color = C.Ink),
                            modifier = Modifier.fillMaxWidth().heightIn(min = 110.dp, max = 220.dp).clip(shape).background(C.Bg)
                                .border(1.dp, C.Line, shape).padding(10.dp),
                        )
                        Gap(8)
                        Btn("Yedeği yükle", {
                            try {
                                val o = JSONObject(impTxt.trim())
                                if (o.optString("app") != "mototax" || o.optJSONObject("settings") == null) throw IllegalArgumentException()
                                store.replace(fromJson(o))
                                showImport = false; impTxt = ""; impErr = null
                                Toast.makeText(ctx, "Yedek yüklendi.", Toast.LENGTH_SHORT).show()
                            } catch (ex: Exception) {
                                impErr = "Bu metin bir mototax yedeği değil. Tamamını kopyaladığından emin ol."
                            }
                        }, Modifier.fillMaxWidth())
                        impErr?.let { HintText(it, C.Red) }
                    }
                }
            }
            Panel {
                Btn(
                    if (resetArm) "Evet, tüm verileri sil" else "Tüm verileri sil",
                    { if (!resetArm) resetArm = true else { store.replace(AppData()); resetArm = false } },
                    Modifier.fillMaxWidth(), kind = if (resetArm) 3 else 2,
                )
                if (resetArm) {
                    Text("Bu işlem geri alınamaz. Vazgeç", color = C.Mute, fontSize = 14.sp,
                        modifier = Modifier.align(Alignment.CenterHorizontally).padding(top = 10.dp).clickable { resetArm = false })
                }
            }
            Gap(4)
        }
    }
}

@Composable
fun SField(label: String, value: Double, unit: String, hint: String? = null, resetKey: Any? = null, onValue: (Double) -> Unit) {
    var t by remember(resetKey) { mutableStateOf(inputOf(value)) }
    FieldLabel(label)
    NumField(t, { nv ->
        t = nv
        if (nv.isBlank()) onValue(0.0) else parseNum(nv)?.let { v -> if (v >= 0) onValue(v) }
    }, unit, Modifier.fillMaxWidth())
    if (hint != null) HintText(hint)
}

@Composable
fun ModelPicker(key: String, onPick: (String) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val shape = RoundedCornerShape(12.dp)
    Box {
        Row(
            Modifier.fillMaxWidth().height(56.dp).clip(shape).background(C.Bg).border(1.dp, C.Line, shape)
                .clickable { open = true }.padding(horizontal = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(modelOf(key).name, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, modifier = Modifier.weight(1f))
            LineIcon("chev", C.Mute, Modifier.scale(0.9f), size = 18.dp)
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }, modifier = Modifier.background(C.Card)) {
            MODELS.forEach { m ->
                DropdownMenuItem(
                    text = { Text(m.name, fontWeight = if (m.key == key) FontWeight.Bold else FontWeight.Medium) },
                    onClick = { onPick(m.key); open = false },
                )
            }
        }
    }
}

@Composable
fun RadioOpt(on: Boolean, title: String, sub: String, onClick: () -> Unit) {
    val bc by animateColorAsState(if (on) C.Ink else C.Line, label = "rb")
    val ring by animateDpAsState(if (on) 7.dp else 2.dp, label = "rr")
    val shape = RoundedCornerShape(12.dp)
    Row(
        Modifier.fillMaxWidth().clip(shape).background(C.Bg).border(if (on) 2.dp else 1.dp, bc, shape).clickable { onClick() }.padding(14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(22.dp).border(ring, if (on) C.Ink else C.Mute, CircleShape))
        Column(Modifier.padding(start = 12.dp)) {
            Text(title, fontWeight = FontWeight.Bold, fontSize = 15.sp)
            Text(sub, color = C.Mute, fontSize = 13.sp, lineHeight = 17.sp)
        }
    }
}

/* ================= SETUP ================= */

@Composable
fun SetupScreen(store: Store) {
    var model by rememberSaveable { mutableStateOf("pcx") }
    var odo by rememberSaveable { mutableStateOf("") }
    var oil by rememberSaveable { mutableStateOf("") }
    var rate by rememberSaveable { mutableStateOf("") }
    var fuel by rememberSaveable { mutableStateOf("") }
    var err by remember { mutableStateOf<String?>(null) }

    fun start() {
        val o = parseNum(odo)
        val r = parseNum(rate)
        if (o == null || o < 0) { err = "Göstergedeki kilometreyi gir."; return }
        if (r == null || r <= 0) { err = "Paket başı ücreti gir."; return }
        val y = parseNum(oil)
        val f = parseNum(fuel)
        val st = Settings(
            setup = true, model = model, rate = r, fuelPrice = if (f != null && f > 0) f else 0.0,
            cons = modelOf(model).cons, startOdo = o.roundToInt(),
        )
        val log = if (y != null && y >= 0 && y <= o) listOf(MLog(newId(), today(), y.roundToInt(), "yag", 0.0, true)) else emptyList()
        store.replace(AppData(st, store.data.days, log))
    }

    Column(Modifier.fillMaxSize().background(C.Bg).imePadding()) {
        TopBar(null)
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
            Hero {
                Text("Hoş geldin", color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 48.sp, lineHeight = 50.sp)
                Gap(6)
                Text("Dört bilgi yeter. Gerisini mototax hesaplar, hepsini sonra Ayarlar'dan değiştirebilirsin.", color = C.OnDarkMute, lineHeight = 21.sp)
            }
            Column(Modifier.padding(16.dp)) {
                Panel {
                    FieldLabel("Motorun")
                    ModelPicker(model) { model = it }
                    Gap(14)
                    FieldLabel("Göstergedeki kilometre")
                    NumField(odo, { odo = it }, "km", Modifier.fillMaxWidth(), placeholder = "24500", decimal = false)
                    Gap(14)
                    FieldLabel("Son yağ değişimi (bilmiyorsan boş bırak)")
                    NumField(oil, { oil = it }, "km", Modifier.fillMaxWidth(), placeholder = "23000", decimal = false)
                    Gap(14)
                    FieldLabel("Paket başı ücret")
                    NumField(rate, { rate = it }, "₺", Modifier.fillMaxWidth(), placeholder = "45")
                    Gap(14)
                    FieldLabel("Benzin litre fiyatı")
                    NumField(fuel, { fuel = it }, "₺", Modifier.fillMaxWidth(), placeholder = "Pompadaki fiyat", onDone = { start() })
                    err?.let { HintText(it, C.Red) }
                    Gap(16)
                    Btn("Başla", { start() }, Modifier.fillMaxWidth(), kind = 1, height = 60.dp, fontSize = 20.sp)
                }
            }
            Spacer(Modifier.navigationBarsPadding().height(16.dp))
        }
    }
}

/* ================= ENTRY SHEET ================= */

private val QUICK = mapOf(
    "bahsis" to listOf(20, 50, 100, 200),
    "yakit" to listOf(200, 300, 500, 1000),
    "masraf" to listOf(50, 100, 200, 500),
)

@Composable
fun EntrySheet(store: Store, req: SheetReq, cur: String, onClose: () -> Unit) {
    val st = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val scope = rememberCoroutineScope()
    val kb = LocalSoftwareKeyboardController.current
    val haptic = LocalHapticFeedback.current
    var amt by remember { mutableStateOf("") }
    var odoT by remember { mutableStateOf(if (req.mode == "mdone") store.data.curOdo().toString() else "") }
    var cat by remember { mutableStateOf("yemek") }
    var err by remember { mutableStateOf<String?>(null) }
    val fr = remember { FocusRequester() }
    LaunchedEffect(Unit) {
        delay(320)
        try { fr.requestFocus() } catch (e: Exception) { }
    }

    fun close() {
        kb?.hide()
        scope.launch { st.hide() }.invokeOnCompletion { onClose() }
    }

    fun save(quick: Double? = null) {
        if (req.mode == "mdone") {
            val o = parseNum(odoT)
            val a = parseNum(amt) ?: 0.0
            if (o == null || o < 0) { err = "Kilometreyi gir."; return }
            store.update { d -> d.copy(log = d.log + MLog(newId(), today(), o.roundToInt(), req.item, max(0.0, a))) }
        } else {
            val a = quick ?: parseNum(amt)
            if (a == null || a <= 0) { err = "Bir tutar gir ya da hazır tutarlardan birini seç."; return }
            val t = if (req.mode == "masraf") cat else req.mode
            store.update { d -> d.withDay(cur) { day -> day.copy(items = day.items + Entry(newId(), t, a)) } }
        }
        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        close()
    }

    val title = when (req.mode) {
        "bahsis" -> "Bahşiş ekle"
        "yakit" -> "Yakıt aldım"
        "masraf" -> "Masraf ekle"
        else -> itemName(req.item)
    }

    ModalBottomSheet(onDismissRequest = onClose, sheetState = st, containerColor = C.Card) {
        Column(Modifier.fillMaxWidth().padding(start = 20.dp, end = 20.dp, bottom = 20.dp)) {
            Text(title, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 30.sp)
            Gap(14)
            if (req.mode == "mdone") {
                FieldLabel("Kaçıncı kilometrede yapıldı?")
                NumField(odoT, { odoT = it }, "km", Modifier.fillMaxWidth(), decimal = false)
                Gap(14)
                FieldLabel("Ödediğin tutar (isteğe bağlı)")
                NumField(amt, { amt = it }, "₺", Modifier.fillMaxWidth(), placeholder = "0", big = true, focusRequester = fr, onDone = { save() })
                HintText("Tutar bugünün giderine eklenir.")
            } else {
                if (req.mode == "masraf") {
                    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        EXP.forEach { (k, l) -> PillChip(l, cat == k) { cat = k } }
                    }
                    Gap(14)
                }
                NumField(amt, { amt = it }, "₺", Modifier.fillMaxWidth(), placeholder = "0", big = true, focusRequester = fr, onDone = { save() })
                Gap(12)
                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    (QUICK[req.mode] ?: emptyList()).forEach { n -> PillChip("$n ₺") { save(n.toDouble()) } }
                }
            }
            err?.let { HintText(it, C.Red) }
            Gap(16)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Btn("Vazgeç", { close() }, Modifier.weight(1f), kind = 2, height = 56.dp)
                Btn("Kaydet", { save() }, Modifier.weight(1f), kind = 1, height = 56.dp)
            }
        }
    }
}
