package com.mototax.app

import androidx.activity.compose.BackHandler
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.ProvideTextStyle
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/* ---------------- theme ---------------- */

object C {
    val Graphite = Color(0xFF232529)
    val Graphite2 = Color(0xFF30333A)
    val Bg = Color(0xFFE4E5E7)
    val Card = Color(0xFFF8F8F9)
    val Line = Color(0xFFD4D6DA)
    val Ink = Color(0xFF16171A)
    val Mute = Color(0xFF686B72)
    val OnDark = Color(0xFFF2F2F0)
    val OnDarkMute = Color(0xFFA2A5AC)
    val Amber = Color(0xFFF5C518)
    val AmberText = Color(0xFF7A5E00)
    val Red = Color(0xFFD23F3F)
    val RedSoft = Color(0xFFFF8A8E)
    val BarIdle = Color(0xFFC6C8CD)
}

val Barlow = FontFamily(
    Font(R.font.barlow_medium, FontWeight.Medium),
    Font(R.font.barlow_semibold, FontWeight.SemiBold),
    Font(R.font.barlow_bold, FontWeight.Bold),
)
val BarlowC = FontFamily(
    Font(R.font.barlowcondensed_semibold, FontWeight.SemiBold),
    Font(R.font.barlowcondensed_bold, FontWeight.Bold),
)

data class SheetReq(val mode: String, val item: String = "")

/** Only used by debug builds to film the app with sample data. */
data class DemoOpts(val tab: Int = 0, val sheet: String? = null, val tour: Boolean = false, val month: Boolean = false)

/* ---------------- app shell ---------------- */

@Composable
fun MototaxApp(store: Store, demo: DemoOpts = DemoOpts()) {
    ProvideTextStyle(TextStyle(fontFamily = Barlow, fontWeight = FontWeight.Medium, fontSize = 16.sp, color = C.Ink)) {
        var splash by remember { mutableStateOf(true) }
        LaunchedEffect(Unit) { delay(1400); splash = false }
        Box(Modifier.fillMaxSize().background(C.Graphite)) {
            if (!store.data.s.setup) SetupScreen(store) else MainShell(store, demo)
            AnimatedVisibility(visible = splash, enter = EnterTransition.None, exit = fadeOut(tween(380))) { Splash() }
        }
    }
}

private val TAB_LABELS = listOf("Bugün", "Rapor", "Motor", "Ayarlar")
private val TAB_ICONS = listOf("box", "bars", "bike", "sliders")

@Composable
fun MainShell(store: Store, demo: DemoOpts = DemoOpts()) {
    var tab by rememberSaveable { mutableIntStateOf(demo.tab) }
    var cur by rememberSaveable { mutableStateOf(today()) }
    var sheet by remember { mutableStateOf(demo.sheet?.let { SheetReq(it) }) }
    if (demo.tour) {
        LaunchedEffect(Unit) {
            delay(2600)
            repeat(3) {
                store.update { a -> a.withDay(today()) { d -> d.copy(p = d.p + 1) } }
                delay(750)
            }
            delay(1400); tab = 1
            delay(3600); tab = 2
            delay(4200); tab = 0
        }
    }
    val focus = LocalFocusManager.current
    BackHandler(enabled = tab != 0) { tab = 0 }
    val imeOn = WindowInsets.ime.getBottom(LocalDensity.current) > 0
    Column(
        Modifier.fillMaxSize().background(C.Bg).imePadding()
            .pointerInput(Unit) { detectTapGestures(onTap = { focus.clearFocus() }) }
    ) {
        TopBar(km = if (tab == 2) null else store.data.curOdo())
        Box(Modifier.weight(1f).fillMaxWidth()) {
            AnimatedContent(
                targetState = tab,
                transitionSpec = {
                    val dir = if (targetState > initialState) 1 else -1
                    (slideInHorizontally(tween(280, easing = FastOutSlowInEasing)) { w -> w / 6 * dir } + fadeIn(tween(240)))
                        .togetherWith(slideOutHorizontally(tween(220)) { w -> -w / 8 * dir } + fadeOut(tween(160)))
                },
                label = "tab",
            ) { t ->
                when (t) {
                    0 -> TodayScreen(store, cur, { cur = it }, { tab = it }, { sheet = it })
                    1 -> ReportScreen(store, demo.month) { k -> cur = k; tab = 0 }
                    2 -> MotorScreen(store) { sheet = it }
                    else -> SettingsScreen(store)
                }
            }
        }
        AnimatedVisibility(visible = !imeOn, enter = expandVertically(), exit = shrinkVertically()) {
            BottomNav(tab) { focus.clearFocus(); tab = it }
        }
    }
    sheet?.let { req -> EntrySheet(store, req, cur) { sheet = null } }
}

@Composable
fun TopBar(km: Int?) {
    Row(
        Modifier.fillMaxWidth().background(C.Graphite).statusBarsPadding().height(56.dp).padding(horizontal = 18.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Logo()
        Spacer(Modifier.weight(1f))
        AnimatedVisibility(visible = km != null, enter = fadeIn(), exit = fadeOut()) {
            Text(
                "${intFmt(km ?: 0)} km", color = C.OnDarkMute, fontFamily = BarlowC, fontWeight = FontWeight.SemiBold, fontSize = 16.sp,
                modifier = Modifier.clip(RoundedCornerShape(20.dp)).background(C.Graphite2).padding(horizontal = 12.dp, vertical = 4.dp),
            )
        }
    }
}

@Composable
fun Logo(scale: Float = 1f) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Canvas(Modifier.size((22 * scale).dp, (18 * scale).dp)) {
            drawRoundRect(C.Amber, cornerRadius = CornerRadius(4.dp.toPx() * scale))
            drawRect(C.Graphite, topLeft = Offset(size.width * 0.41f, 0f), size = Size(size.width * 0.18f, size.height * 0.38f))
        }
        Spacer(Modifier.width((9 * scale).dp))
        Text("mototax", color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = (26 * scale).sp)
    }
}

@Composable
fun BottomNav(tab: Int, onTab: (Int) -> Unit) {
    Row(Modifier.fillMaxWidth().background(C.Graphite).navigationBarsPadding().padding(top = 8.dp, bottom = 8.dp)) {
        TAB_LABELS.forEachIndexed { i, label ->
            val sel = tab == i
            val bg by animateColorAsState(if (sel) C.Amber else Color.Transparent, tween(250), label = "nb")
            val fg by animateColorAsState(if (sel) C.Ink else C.OnDarkMute, tween(250), label = "nf")
            val lc by animateColorAsState(if (sel) C.OnDark else C.OnDarkMute, tween(250), label = "nl")
            Column(
                Modifier.weight(1f).clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { onTab(i) },
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Box(Modifier.width(60.dp).height(32.dp).clip(RoundedCornerShape(16.dp)).background(bg), contentAlignment = Alignment.Center) {
                    NavIcon(TAB_ICONS[i], sel, fg)
                }
                Spacer(Modifier.height(4.dp))
                Text(label, color = lc, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

/* ---------------- splash: speedometer sweep ---------------- */

@Composable
fun Splash() {
    val v = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        delay(120)
        v.animateTo(1f, tween(620, easing = FastOutSlowInEasing))
        v.animateTo(0.3f, tween(480, easing = FastOutSlowInEasing))
    }
    Box(Modifier.fillMaxSize().background(C.Graphite), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Canvas(Modifier.size(230.dp, 132.dp)) {
                val cx = size.width / 2f
                val cy = size.height - 12.dp.toPx()
                val r = size.width / 2f - 14.dp.toPx()
                val sw = 7.dp.toPx()
                val tl = Offset(cx - r, cy - r)
                val sz = Size(r * 2, r * 2)
                drawArc(C.Graphite2, 180f, 180f, false, tl, sz, style = Stroke(sw, cap = StrokeCap.Round))
                drawArc(C.Amber, 180f, 180f * v.value, false, tl, sz, style = Stroke(sw, cap = StrokeCap.Round))
                for (i in 0..10) {
                    val a = Math.toRadians(180.0 + 18.0 * i)
                    val r1 = r - 16.dp.toPx()
                    val r2 = r - (if (i % 5 == 0) 30 else 23).dp.toPx()
                    drawLine(
                        C.OnDarkMute,
                        Offset(cx + r1 * cos(a).toFloat(), cy + r1 * sin(a).toFloat()),
                        Offset(cx + r2 * cos(a).toFloat(), cy + r2 * sin(a).toFloat()),
                        strokeWidth = 2.dp.toPx(), cap = StrokeCap.Round,
                    )
                }
                val na = Math.toRadians(180.0 + 180.0 * v.value)
                val nl = r - 26.dp.toPx()
                drawLine(C.OnDark, Offset(cx, cy), Offset(cx + nl * cos(na).toFloat(), cy + nl * sin(na).toFloat()), strokeWidth = 4.dp.toPx(), cap = StrokeCap.Round)
                drawCircle(C.Amber, 9.dp.toPx(), Offset(cx, cy))
                drawCircle(C.Graphite, 3.5.dp.toPx(), Offset(cx, cy))
            }
            Spacer(Modifier.height(22.dp))
            Logo(1.5f)
        }
    }
}

/* ---------------- icons (drawn, animatable) ---------------- */

@Composable
fun LineIcon(kind: String, color: Color, modifier: Modifier = Modifier, size: Dp = 22.dp, t: Float = 1f) {
    Canvas(modifier.size(size)) { drawIconKind(kind, color, this.size.width / 24f, t) }
}

@Composable
fun NavIcon(kind: String, selected: Boolean, color: Color) {
    val a = remember { Animatable(1f) }
    LaunchedEffect(selected) {
        if (selected) {
            a.snapTo(0f)
            a.animateTo(1f, tween(700, easing = FastOutSlowInEasing))
        }
    }
    LineIcon(kind, color, size = 24.dp, t = a.value)
}

private fun DrawScope.drawIconKind(kind: String, color: Color, u: Float, t: Float) {
    val sw = Stroke(width = 2f * u, cap = StrokeCap.Round, join = StrokeJoin.Round)
    fun o(x: Float, y: Float) = Offset(x * u, y * u)
    fun poly(closed: Boolean, vararg pts: Float): Path {
        val p = Path()
        p.moveTo(pts[0] * u, pts[1] * u)
        var i = 2
        while (i < pts.size) { p.lineTo(pts[i] * u, pts[i + 1] * u); i += 2 }
        if (closed) p.close()
        return p
    }
    fun line(x1: Float, y1: Float, x2: Float, y2: Float, w: Float = 2f) =
        drawLine(color, o(x1, y1), o(x2, y2), strokeWidth = w * u, cap = StrokeCap.Round)
    val wave = sin(PI * t).toFloat()
    when (kind) {
        "box" -> translate(top = -3f * wave * u) {
            drawPath(poly(true, 3f, 8f, 12f, 3f, 21f, 8f, 21f, 16f, 12f, 21f, 3f, 16f), color, style = sw)
            drawPath(poly(false, 3f, 8f, 12f, 13f, 21f, 8f), color, style = sw)
            line(12f, 13f, 12f, 21f)
        }
        "bars" -> {
            val xs = floatArrayOf(5f, 12f, 19f)
            val tops = floatArrayOf(11f, 4f, 14f)
            for (i in 0..2) {
                val local = (t * 1.6f - i * 0.25f).coerceIn(0f, 1f)
                val e = 1f - (1f - local) * (1f - local)
                val top = 20f - (20f - tops[i]) * (0.25f + 0.75f * e)
                line(xs[i], 20f, xs[i], top, 2.6f)
            }
        }
        "bike" -> translate(left = 1.5f * wave * u) {
            val ang = t * 540f
            for (c in listOf(o(5.5f, 16.5f), o(18.5f, 16.5f))) {
                drawCircle(color, 3.5f * u, c, style = sw)
                rotate(ang, pivot = c) {
                    drawLine(color, Offset(c.x - 3.5f * u, c.y), Offset(c.x + 3.5f * u, c.y), strokeWidth = 1.3f * u)
                }
            }
            drawPath(poly(false, 5.5f, 16.5f, 9f, 9f, 14f, 9f, 18.5f, 16.5f), color, style = sw)
            drawPath(poly(false, 14f, 9f, 12.5f, 5f, 10f, 5f), color, style = sw)
        }
        "sliders" -> {
            val rows = listOf(Triple(6f, 15f, -6f), Triple(12f, 9f, 7f), Triple(18f, 17f, -5f))
            for ((y, x0, d) in rows) {
                line(4f, y, 20f, y)
                drawCircle(color, 2.6f * u, o(x0 + d * wave, y))
            }
        }
        "coin" -> {
            drawCircle(color, 8.5f * u, o(12f, 12f), style = sw)
            drawCircle(color, 4.5f * u, o(12f, 12f), style = sw)
        }
        "fuel" -> {
            drawRoundRect(color, topLeft = o(4f, 3f), size = Size(10f * u, 18f * u), cornerRadius = CornerRadius(2f * u), style = sw)
            line(4f, 10f, 14f, 10f)
            drawPath(poly(false, 14f, 8f, 17f, 8f, 19f, 10f, 19f, 17.5f), color, style = sw)
            drawPath(poly(false, 19f, 17.5f, 17.5f, 19f, 16f, 17.5f, 16f, 14f, 14f, 14f), color, style = sw)
        }
        "rcpt" -> {
            drawPath(poly(true, 6f, 3f, 18f, 3f, 18f, 21f, 15f, 19f, 12f, 21f, 9f, 19f, 6f, 21f), color, style = sw)
            line(9f, 8f, 15f, 8f); line(9f, 12f, 15f, 12f); line(9f, 16f, 12f, 16f)
        }
        "wrench" -> {
            line(5f, 19f, 12.5f, 11.5f, 2.8f)
            drawArc(color, 120f, 290f, false, o(11f, 3.5f), Size(9.5f * u, 9.5f * u), style = sw)
        }
        "left" -> drawPath(poly(false, 15f, 5f, 8f, 12f, 15f, 19f), color, style = sw)
        "right" -> drawPath(poly(false, 9f, 5f, 16f, 12f, 9f, 19f), color, style = sw)
        "chev" -> drawPath(poly(false, 9f, 6f, 15f, 12f, 9f, 18f), color, style = sw)
        "close" -> { line(6f, 6f, 18f, 18f); line(18f, 6f, 6f, 18f) }
        "minus" -> line(6f, 12f, 18f, 12f, 2.4f)
        "check" -> drawPath(poly(false, 5f, 12.5f, 10f, 17.5f, 19f, 7f), color, style = sw)
    }
}

/* ---------------- components ---------------- */

@Composable
fun Hero(content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().background(C.Graphite).padding(start = 18.dp, end = 18.dp, top = 4.dp, bottom = 24.dp), content = content)
}

@Composable
fun Panel(modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Column(
        modifier.fillMaxWidth().clip(shape).background(C.Card).border(1.dp, C.Line, shape).animateContentSize().padding(16.dp),
        content = content,
    )
}

@Composable
fun PanelTitle(text: String, trailing: (@Composable () -> Unit)? = null) {
    Row(Modifier.fillMaxWidth().padding(bottom = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(text, fontWeight = FontWeight.Bold, fontSize = 17.sp, modifier = Modifier.weight(1f))
        trailing?.invoke()
    }
}

@Composable
fun GroupLabel(text: String) {
    Text(text, color = C.Mute, fontWeight = FontWeight.Bold, fontSize = 14.sp, modifier = Modifier.padding(start = 4.dp, top = 4.dp))
}

@Composable
fun FieldLabel(text: String) {
    Text(text, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, modifier = Modifier.padding(start = 2.dp, bottom = 6.dp))
}

@Composable
fun HintText(text: String, color: Color = C.Mute, modifier: Modifier = Modifier) {
    Text(text, color = color, fontSize = 14.sp, lineHeight = 19.sp, modifier = modifier.padding(top = 8.dp, start = 2.dp))
}

@Composable
fun Hairline() {
    Box(Modifier.fillMaxWidth().height(1.dp).background(C.Line))
}

@Composable
fun Gap(h: Int) = Spacer(Modifier.height(h.dp))

/** kind: 0 dark, 1 amber, 2 ghost, 3 red */
@Composable
fun Btn(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    kind: Int = 0,
    height: Dp = 52.dp,
    fontSize: TextUnit = 16.sp,
    condensed: Boolean = false,
    icon: (@Composable () -> Unit)? = null,
) {
    val src = remember { MutableInteractionSource() }
    val pressed by src.collectIsPressedAsState()
    val sc by animateFloatAsState(if (pressed) 0.96f else 1f, spring(stiffness = Spring.StiffnessMedium), label = "press")
    val bg = when (kind) { 1 -> C.Amber; 2 -> C.Bg; 3 -> C.Red; else -> C.Ink }
    val fg = when (kind) { 1 -> C.Ink; 2 -> C.Ink; 3 -> Color.White; else -> C.Card }
    val shape = RoundedCornerShape(12.dp)
    Row(
        modifier.height(height)
            .graphicsLayer { scaleX = sc; scaleY = sc }
            .clip(shape)
            .background(bg)
            .then(if (kind == 2) Modifier.border(1.dp, C.Line, shape) else Modifier)
            .clickable(interactionSource = src, indication = LocalIndication.current) { onClick() }
            .padding(horizontal = 18.dp),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (icon != null) { icon(); Spacer(Modifier.width(10.dp)) }
        Text(text, color = fg, fontWeight = FontWeight.Bold, fontSize = fontSize, fontFamily = if (condensed) BarlowC else Barlow, maxLines = 1)
    }
}

@Composable
fun PillChip(text: String, on: Boolean = false, onClick: () -> Unit) {
    val bg by animateColorAsState(if (on) C.Ink else C.Bg, label = "cb")
    val fg by animateColorAsState(if (on) C.Card else C.Ink, label = "cf")
    val shape = RoundedCornerShape(22.dp)
    Box(
        Modifier.clip(shape).background(bg).border(1.dp, if (on) C.Ink else C.Line, shape).clickable { onClick() }
            .padding(horizontal = 16.dp, vertical = 11.dp)
    ) { Text(text, color = fg, fontWeight = FontWeight.Bold, fontSize = 15.sp) }
}

/** Number input with a ✓ (Done) key that saves and closes the keyboard. */
@Composable
fun NumField(
    value: String,
    onChange: (String) -> Unit,
    unit: String,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    big: Boolean = false,
    decimal: Boolean = true,
    focusRequester: FocusRequester? = null,
    onDone: () -> Unit = {},
) {
    val focus = LocalFocusManager.current
    val kb = LocalSoftwareKeyboardController.current
    val src = remember { MutableInteractionSource() }
    val focused by src.collectIsFocusedAsState()
    val border by animateColorAsState(if (focused) C.Ink else C.Line, label = "fb")
    val style = TextStyle(
        fontFamily = if (big) BarlowC else Barlow, fontWeight = if (big) FontWeight.Bold else FontWeight.SemiBold,
        fontSize = if (big) 34.sp else 20.sp, color = C.Ink,
    )
    val shape = RoundedCornerShape(12.dp)
    BasicTextField(
        value = value,
        onValueChange = onChange,
        singleLine = true,
        interactionSource = src,
        textStyle = style,
        cursorBrush = SolidColor(C.Ink),
        keyboardOptions = KeyboardOptions(keyboardType = if (decimal) KeyboardType.Decimal else KeyboardType.Number, imeAction = ImeAction.Done),
        keyboardActions = KeyboardActions(onDone = { onDone(); focus.clearFocus(); kb?.hide() }),
        modifier = modifier.then(if (focusRequester != null) Modifier.focusRequester(focusRequester) else Modifier),
        decorationBox = { inner ->
            Row(
                Modifier.fillMaxWidth().heightIn(min = if (big) 66.dp else 56.dp).clip(shape).background(C.Bg)
                    .border(if (focused) 2.dp else 1.dp, border, shape).padding(horizontal = 14.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(Modifier.weight(1f)) {
                    if (value.isEmpty()) Text(placeholder, style = style.copy(color = C.Mute.copy(alpha = 0.55f)), maxLines = 1)
                    inner()
                }
                if (unit.isNotEmpty()) Text(unit, color = C.Mute, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(start = 8.dp))
            }
        },
    )
}

@Composable
fun RoundIconBtn(kind: String, onClick: () -> Unit, enabled: Boolean = true) {
    Box(
        Modifier.size(44.dp).alpha(if (enabled) 1f else 0.3f).clip(CircleShape).background(C.Graphite2)
            .clickable(enabled = enabled) { onClick() },
        contentAlignment = Alignment.Center,
    ) { LineIcon(kind, C.OnDark, size = 20.dp) }
}

@Composable
fun DateNav(
    title: String,
    sub: String?,
    subAction: (() -> Unit)?,
    subActionText: String,
    onPrev: () -> Unit,
    onNext: (() -> Unit)?,
) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        RoundIconBtn("left", onPrev)
        Column(Modifier.weight(1f).padding(horizontal = 8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            AnimatedContent(targetState = title, transitionSpec = { fadeIn(tween(220)).togetherWith(fadeOut(tween(140))) }, label = "dt") { tt ->
                Text(tt, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 22.sp, color = C.OnDark, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            if (subAction != null) {
                Text(subActionText, color = C.Amber, fontSize = 14.sp, fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.clip(RoundedCornerShape(8.dp)).clickable { subAction() }.padding(horizontal = 6.dp, vertical = 2.dp))
            } else if (sub != null) {
                Text(sub, color = C.OnDarkMute, fontSize = 14.sp, modifier = Modifier.padding(vertical = 2.dp))
            }
        }
        RoundIconBtn("right", { onNext?.invoke() }, enabled = onNext != null)
    }
}

/** Large money figure that counts to its new value. */
@Composable
fun BigMoney(v: Double, size: TextUnit = 76.sp) {
    val a by animateFloatAsState(v.toFloat(), tween(600, easing = FastOutSlowInEasing), label = "money")
    Row(verticalAlignment = Alignment.Bottom) {
        Text(intFmt(a.roundToInt()), fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = size, lineHeight = size,
            color = if (v < 0) C.RedSoft else C.OnDark)
        Text("₺", fontFamily = BarlowC, fontWeight = FontWeight.SemiBold, fontSize = size * 0.4f, color = C.OnDarkMute,
            modifier = Modifier.padding(start = 6.dp, bottom = (size.value * 0.13f).dp))
    }
}

@Composable
fun Stat(label: String, value: String, modifier: Modifier = Modifier) {
    Column(modifier) {
        Text(label, color = C.OnDarkMute, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        Text(value, color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 24.sp, maxLines = 1)
    }
}

@Composable
fun Segmented(opts: List<String>, sel: Int, onSel: (Int) -> Unit) {
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(C.Graphite2).padding(4.dp)) {
        opts.forEachIndexed { i, o ->
            val on = i == sel
            val bg by animateColorAsState(if (on) C.Amber else Color.Transparent, label = "sb")
            val fg by animateColorAsState(if (on) C.Ink else C.OnDarkMute, label = "sf")
            Box(
                Modifier.weight(1f).height(42.dp).clip(RoundedCornerShape(9.dp)).background(bg).clickable { onSel(i) },
                contentAlignment = Alignment.Center,
            ) { Text(o, color = fg, fontWeight = FontWeight.Bold) }
        }
    }
}

@Composable
fun RecordRow(icon: String, title: String, sub: String?, amount: String, onDelete: (() -> Unit)?, onClick: (() -> Unit)? = null) {
    Row(
        Modifier.fillMaxWidth().then(if (onClick != null) Modifier.clickable { onClick() } else Modifier).padding(vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(40.dp).clip(RoundedCornerShape(10.dp)).background(C.Bg), contentAlignment = Alignment.Center) {
            LineIcon(icon, C.Mute, size = 20.dp)
        }
        Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
            Text(title, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (sub != null) Text(sub, color = C.Mute, fontSize = 13.sp, maxLines = 1)
        }
        Text(amount, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 20.sp)
        if (onDelete != null) {
            Box(Modifier.padding(start = 4.dp).size(40.dp).clip(CircleShape).clickable { onDelete() }, contentAlignment = Alignment.Center) {
                LineIcon("close", C.Mute, size = 18.dp)
            }
        }
        if (onClick != null) LineIcon("chev", C.Mute, size = 18.dp, modifier = Modifier.padding(start = 6.dp))
    }
}

/** 10-segment gauge that fills one segment at a time. */
@Composable
fun Gauge(filled: Int, color: Color, delayMs: Int) {
    val a = remember { Animatable(0f) }
    LaunchedEffect(filled) {
        a.animateTo(filled.toFloat(), tween(durationMillis = 70 * filled.coerceAtLeast(1), delayMillis = delayMs, easing = LinearEasing))
    }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(3.dp)) {
        repeat(10) { i ->
            val on = a.value > i + 0.01f
            Box(Modifier.weight(1f).height(8.dp).clip(RoundedCornerShape(2.dp)).background(if (on) color else C.Line))
        }
    }
}

/** Odometer: each digit rolls up on its drum. */
@Composable
fun Odometer(v: Int) {
    val s = intFmt(v)
    Row(verticalAlignment = Alignment.Bottom) {
        var di = 0
        for (ch in s) {
            if (ch.isDigit()) {
                OdoDigit(ch - '0', di * 80)
                Spacer(Modifier.width(4.dp))
                di++
            } else {
                Text(ch.toString(), color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 40.sp,
                    modifier = Modifier.padding(end = 4.dp))
            }
        }
        Text("km", color = C.OnDarkMute, fontFamily = BarlowC, fontWeight = FontWeight.SemiBold, fontSize = 20.sp,
            modifier = Modifier.padding(start = 4.dp, bottom = 6.dp))
    }
}

@Composable
fun OdoDigit(d: Int, delayMs: Int) {
    val h = 54.dp
    val hPx = with(LocalDensity.current) { h.toPx() }
    val a = remember { Animatable(0f) }
    LaunchedEffect(d) { a.animateTo(d.toFloat(), tween(800, delayMillis = delayMs, easing = FastOutSlowInEasing)) }
    Box(Modifier.width(36.dp).height(h).clip(RoundedCornerShape(7.dp)).background(C.Graphite2)) {
        Column(
            Modifier.wrapContentHeight(Alignment.Top, unbounded = true)
                .offset { IntOffset(0, (-a.value * hPx).roundToInt()) }
        ) {
            for (n in 0..9) {
                Box(Modifier.width(36.dp).height(h), contentAlignment = Alignment.Center) {
                    Text("$n", color = C.OnDark, fontFamily = BarlowC, fontWeight = FontWeight.Bold, fontSize = 38.sp)
                }
            }
        }
        Box(Modifier.fillMaxWidth().height(10.dp).background(Color(0x33000000)))
        Box(Modifier.fillMaxWidth().height(10.dp).align(Alignment.BottomCenter).background(Color(0x33000000)))
    }
}
