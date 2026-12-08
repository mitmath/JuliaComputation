### A Pluto.jl notebook ###
# v1.0.3

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    return quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ 4473673b-bc71-45e8-91ef-237136c9dce4
begin
    using Plots, PlutoUI, Random, Statistics, HypertextLiteral

    BG   = "#F1F7EE"   # page background
    NAVY = "#1E4D2B"   # voltage
    RED  = "#D1495B"   # sodium
    TEAL = "#00798C"   # potassium
    GOLD = "#7FA650"   # accents
    GREY = "#8A9A8C"

    default(linewidth = 2.5, framestyle = :box, gridalpha = 0.15,
            background_color = BG, legend = :topright,
            size = (760, 340), margin = 4Plots.mm,
            guidefontsize = 11, tickfontsize = 9, legendfontsize = 9)
    nothing
end

# ╔═╡ b8e38f3a-bd6f-450a-8b68-60759eae0911
begin
    using Base64
    fig_path = "gif_1.gif"
    HTML("<img src='data:image/png;base64,$(base64encode(read(fig_path)))' width='1000'>")
end

# ╔═╡ 84d1c206-b303-41a2-bd98-bab364554f00
html"""
<style>
:root {
  --main-bg-color: #F1F7EE;
  --pluto-output-color: #1F2D24;
  --pluto-output-h-color: #1E4D2B;
}
body { background-color: #F1F7EE; }
main {
  max-width: 900px;
  margin-left: auto !important;
  margin-right: auto !important;
}
pluto-output { font-size: 15px; line-height: 1.55; }
pluto-output h1 { font-size: 2.3rem; border-bottom: 3px solid #7FA650; padding-bottom: 0.3em; }
pluto-output h2 { border-bottom: 1px solid #C9DDBF; padding-bottom: 0.2em; margin-top: 1.4em; }
pluto-output table { font-size: 16px; }
pluto-output .admonition { border-radius: 8px; }
pluto-output img { display: block; margin-left: auto; margin-right: auto; }
</style>
"""

# ╔═╡ 2b2dcb90-08a6-4691-8430-d2ea98206538
md"""
# The Hodgkin–Huxley equations
```math
\begin{aligned}
C\frac{dV}{dt} &= I_{\text{inj}} - \bar g_{Na}\,m^3h\,(V-E_{Na}) - \bar g_K\,n^4\,(V-E_K) - g_L\,(V-E_L)\\[4pt]
\frac{dx}{dt} &= \alpha_x(V)\,(1-x) - \beta_x(V)\,x, \qquad x\in\{m,h,n\}
\end{aligned}
```
"""

# ╔═╡ 5de15a64-cdce-4c93-9ca7-96eb0c304bc7
let
    path1 = "video_1_1.mp4"
    path2 = "video_1_2.mp4"

    video(path) = "data:video/mp4;base64," * base64encode(read(path))

    HTML("""
    <div style="display:flex; gap:16px; justify-content:center;">
      <div style="flex:1; text-align:center;">
        <video controls style="width:100%;" src="$(video(path1))"></video>
        <div style="font-size:15px; color:#1E4D2B;"></div>
      </div>
      <div style="flex:1; text-align:center;">
        <video controls style="width:100%;" src="$(video(path2))"></video>
        <div style="font-size:15px; color:#1E4D2B;"></div>
      </div>
    </div>
    """)
end

# ╔═╡ a5d8169d-d582-41d1-8e6a-508b9bfb7c35
md"""
## 1. The Biological Setup
"""

# ╔═╡ 179902e3-5c42-4bf2-8f04-562abaae3c2a
md"""
- **Key components:** a semi-permeable membrane with salt water on either side, containing Na⁺ (concentrated **outside**), K⁺ (concentrated **inside**) and negative ions; ion channels in the membrane.
- **Ion channels:** opened and closed by voltage-sensitive gates:

| Gate | Channel | When ``V`` rises | Speed |
|:--|:--|:--|:--|
| ``m`` | Na⁺ | opens | fast |
| ``h`` | Na⁺ | closes | slow |
| ``n`` | K⁺ | opens | slow |

- **Convention:** ``V = V_{\text{in}} - V_{\text{out}}``
- **Driving forces:**
    1. Diffusion: ions move down their concentration gradient (a statistical process; each species diffuses independently, and the channels are selective).
    2. Electrostatic force: due to the charge imbalance across the membrane.
- **Diffusion:** changes the charge at the membrane BUT not the macroscopic concentration on either side, because the ions that move ≪ the ions already there (per μm² of membrane: Na⁺ entering in one spike ~6,000; Na⁺ already inside ~4 billion).
    1. Na⁺ moves in, raising ``V``.
    2. K⁺ moves out, lowering ``V``.
- **Electrostatic force:** even with open gates, diffusion becomes harder and harder because the voltage it builds up opposes it. Each ion has an equilibrium voltage at which the two effects balance:
    1. ``E_{Na} \approx +50`` mV
    2. ``E_K \approx -77`` mV
- **Initial condition (at rest):** ``V \approx -65`` mV.
    - Na⁺ still leaks in and K⁺ still leaks out, but the currents cancel, so ``V`` stays constant.
    - More K⁺ channels than Na⁺ channels are open, so ``V`` sits close to ``E_K``. That is why it is negative.
- **Behaviour we want to explain:** an external stimulus above a threshold triggers an all-or-nothing response (a spike).
"""

# ╔═╡ c04a949b-7929-459f-a1c6-0a2b15054082
md"""
!!! note "Aside: if some Na⁺ and K⁺ channels are open at rest, why don't the concentrations even out?"
    - **They would, if nothing restored them.** The resting leak slowly runs the gradients down.
    - **The leak is tiny.** In a squid axon it changes the internal Na⁺ concentration by roughly 0.001 mM per second, against 50 mM present. Evening out would take hours.
    - **Pumps undo it.** The sodium–potassium pump uses ATP to move 3 Na⁺ out and 2 K⁺ in per cycle, matching the leak. The neuron is held away from equilibrium by a constant supply of energy.
    - **Why the model can ignore this.** A spike lasts milliseconds, and on that timescale the concentrations do not change. So Hodgkin and Huxley treat them, and therefore ``E_{Na}`` and ``E_K``, as constants.

    > A leaky bucket kept full by a running tap: water flows through all the time, but the level stays the same.
"""

# ╔═╡ 4292d5d2-e7d8-4225-b513-c98ea394d4d3
md"""
## 2. What changes V
"""

# ╔═╡ 25f802c5-946d-4291-af40-c4f9bb6e9b71
@htl("""
<div style="border:2px solid #1E4D2B; border-radius:10px; background:#FFFFFF;
            padding:4px 20px; max-width:780px; margin:16px auto;">
$(md"""
```math
C\frac{dV}{dt} = I_{\text{inj}} - \bar g_{Na}\,m^3h\,(V-E_{Na}) - \bar g_K\,n^4\,(V-E_K) - g_L\,(V-E_L)
```
""")
</div>
""")

# ╔═╡ a9bfaacb-b5a0-449f-8a0c-090b1f59b21c
let
    fig_path = "Figure 2 - Capacitor.png"
    HTML("<img src='data:image/png;base64,$(base64encode(read(fig_path)))' style='width:100%; max-width:1000px'>")
end

# ╔═╡ d9b54310-def5-4b12-8f7e-aacf068f4595
let
    flowbox(n, question, body) = @htl("""
    <div style="border:1.5px solid #1E4D2B; border-radius:10px; background:#FFFFFF;
                padding:10px 20px 2px 20px; max-width:750px; margin:0 auto;">
      <div style="font-weight:600; color:#1E4D2B;">$(n). $(question)</div>
      $(body)
    </div>""")

    arrow = @htl("""<div style="text-align:center; font-size:28px; color:#7FA650; line-height:1.3;">↓</div>""")

    s1 = flowbox(1, "The membrane is a capacitor", md"""
    Its voltage changes only when current flows onto it.
    ```math
    C\frac{dV}{dt} = I_{\text{net}}
    ```
    """)

    s2 = flowbox(2, "Where does the current come from?", md"""
    From us, and from ions crossing the membrane.
    ```math
    C\frac{dV}{dt} = I_{\text{inj}} - I_{\text{ion}}
    ```
    """)

    s3 = flowbox(3, "How much current does one ion carry?", md"""
    It depends on how far ``V`` is from that ion's equilibrium voltage ``E``.
    ```math
    I_{\text{ion}} = g\,(V - E)
    ```
    """)

    s4 = flowbox(4, "What sets the conductance?", md"""
    The maximum ``\bar g``, times the fraction of channels open: the gates.
    ```math
    g_{Na} = \bar g_{Na}\,m^3h \qquad\qquad g_K = \bar g_K\,n^4
    ```
    """)

    s5 = flowbox(5, "Put it together", md"""
    Each ion pulls ``V`` toward its own ``E``; the gates decide how hard.
    ```math
    C\frac{dV}{dt} = I_{\text{inj}} - \bar g_{Na}\,m^3h\,(V-E_{Na}) - \bar g_K\,n^4\,(V-E_K) - g_L\,(V-E_L)
    ```
    """)

    @htl("$(s1)$(arrow)$(s2)$(arrow)$(s3)$(arrow)$(s4)$(arrow)$(s5)")
end

# ╔═╡ 0b0263c1-a481-4eb0-9bfb-ab2fb322ea64
md"""
## 3. What changes m, h, n

**Start with a car park.** It has ``N`` spaces, and drivers come and go independently.

- Each **empty** space fills at rate ``\alpha(t)``.
- Each **occupied** space empties at rate ``\beta(t)``.
- Both rates depend on the **time of day** ``t``: arrivals are high in the morning rush, departures high in the evening.

**How does the occupied fraction ``x`` change?**

```math
\frac{dx}{dt} \;=\; \underbrace{\alpha(t)\,(1-x)}_{\text{empty spaces filling}} \;-\; \underbrace{\beta(t)\,x}_{\text{full spaces emptying}}
```

**Now rename things.** The same equation describes a gate:

```math
\begin{aligned}
\textbf{Car park:}\qquad \frac{dx}{dt} &= \alpha(t)\,(1-x) - \beta(t)\,x\\[6pt]
\textbf{Neuron:}\qquad \frac{dm}{dt} &= \alpha_m(V)\,(1-m) - \beta_m(V)\,m
\end{aligned}
```

space ⟷ gate  ·  occupied ⟷ open  ·  time of day ⟷ voltage
"""

# ╔═╡ f63b1271-5bd6-4be0-a360-a44106c65b0c
md"""
#### Question: What do you think the behaviour of x will look like?
"""

# ╔═╡ cec770e8-0018-4d38-b17d-e57e86e54398
md"""
Freeze the time of day, so the rates are constant, and watch the car park fill:

α = $(@bind cp_α Slider(0.1:0.1:3.0, default = 1.0, show_value = true))  

β = $(@bind cp_β Slider(0.1:0.1:3.0, default = 0.5, show_value = true))  

N = $(@bind cp_N Slider([5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000], default = 100, show_value = true))  

speed = $(@bind cp_speed Slider([0.05, 0.1, 0.25, 0.5, 1, 2, 4], default = 1, show_value = true))
"""

# ╔═╡ 4e5768eb-97b5-47e6-91b1-b36960764c55
HTML("""
<div style="text-align:center">
<canvas width="1720" height="680" style="width:100%; max-width:860px;"></canvas>
</div>
<script>
const alpha = $(cp_α), beta = $(cp_β), N = $(cp_N), speed = $(cp_speed)

const canvas = currentScript.previousElementSibling.querySelector("canvas")
const ctx = canvas.getContext("2d")
ctx.scale(2, 2)

const W = 860, H = 340
const BG = "#F1F7EE", NAVY = "#1E4D2B", RED = "#D1495B", TEAL = "#00798C"
const GOLD = "#7FA650", GREY = "#8A9A8C", INK = "#1F2D24", LINE = "#C9DDBF", PINK = "#F6D5D9"

const xinf = alpha / (alpha + beta), tau = 1 / (alpha + beta)
const T = Math.max(1, Math.ceil(6 * tau))
const FRAMES = 480 / speed
const dt = T / FRAMES

const gx0 = 20, gy0 = 44, gw = 370, gh = 252
const cols = Math.ceil(Math.sqrt(N * gw / gh))
const rows = Math.ceil(N / cols)
const cell = Math.min(gw / cols, gh / rows)
const ox = gx0 + (gw - cols * cell) / 2
const oy = gy0 + (gh - rows * cell) / 2

const px0 = 470, px1 = 830, py0 = 280, py1 = 50
const X = (t) => px0 + (px1 - px0) * t / T
const Y = (x) => py0 + (py1 - py0) * x
const fmt = (v) => String(Number(v.toFixed(2)))

let occ, flash, count, t, hist, hold

function reset() {
	occ = new Uint8Array(N)
	flash = new Int8Array(N)
	count = 0
	t = 0
	hist = [[0, 0]]
	hold = 0
}

function step() {
	for (let i = 0; i < N; i++) {
		const r = Math.random()
		if (occ[i]) {
			if (r < beta * dt) { occ[i] = 0; flash[i] = -20; count -= 1 }
		} else {
			if (r < alpha * dt) { occ[i] = 1; flash[i] = 20; count += 1 }
		}
	}
}

function roundedRect(x, y, w, h, r) {
	ctx.beginPath()
	ctx.moveTo(x + r, y)
	ctx.arcTo(x + w, y, x + w, y + h, r)
	ctx.arcTo(x + w, y + h, x, y + h, r)
	ctx.arcTo(x, y + h, x, y, r)
	ctx.arcTo(x, y, x + w, y, r)
	ctx.closePath()
}

function drawCarPark() {
	const big = cell > 8
	for (let i = 0; i < N; i++) {
		const cx = ox + (i % cols) * cell
		const cy = oy + Math.floor(i / cols) * cell
		const f = flash[i]
		if (f > 0) flash[i] = f - 1
		if (f < 0) flash[i] = f + 1

		if (big) {
			if (!occ[i] && f < 0) { ctx.fillStyle = PINK; ctx.fillRect(cx + 1, cy + 1, cell - 2, cell - 2) }
			ctx.strokeStyle = LINE
			ctx.lineWidth = 1
			ctx.strokeRect(cx + 1, cy + 1, cell - 2, cell - 2)
			if (occ[i]) {
				const w = cell * 0.56, h = cell * 0.8
				const x = cx + (cell - w) / 2, y = cy + (cell - h) / 2
				ctx.fillStyle = f > 0 ? TEAL : NAVY
				roundedRect(x, y, w, h, cell * 0.12)
				ctx.fill()
				if (cell > 20) {
					ctx.fillStyle = "rgba(255,255,255,0.55)"
					roundedRect(x + w * 0.15, y + h * 0.18, w * 0.7, h * 0.2, cell * 0.04)
					ctx.fill()
				}
			}
		} else {
			ctx.fillStyle = occ[i] ? (f > 0 ? TEAL : NAVY) : (f < 0 ? RED : "#EAE4D3")
			ctx.fillRect(cx, cy, cell - 0.5, cell - 0.5)
		}
	}
}

function draw() {
	ctx.fillStyle = BG
	ctx.fillRect(0, 0, W, H)

	ctx.fillStyle = NAVY
	ctx.font = "600 15px sans-serif"
	ctx.textAlign = "left"
	ctx.fillText("Car park with " + N + " spaces", gx0, 26)
	ctx.fillText("Fraction of spaces occupied: x", px0, 26)
	ctx.textAlign = "right"
	ctx.font = "13px sans-serif"
	ctx.fillStyle = INK
	ctx.fillText("occupied: " + count + " / " + N, gx0 + gw, 26)

	drawCarPark()

	ctx.textAlign = "left"
	ctx.font = "12px sans-serif"
	ctx.fillStyle = NAVY; ctx.fillRect(gx0, 312, 11, 11)
	ctx.fillStyle = INK; ctx.fillText("parked", gx0 + 17, 322)
	ctx.fillStyle = TEAL; ctx.fillRect(gx0 + 80, 312, 11, 11)
	ctx.fillStyle = INK; ctx.fillText("just arrived", gx0 + 97, 322)
	ctx.fillStyle = cell > 8 ? PINK : RED; ctx.fillRect(gx0 + 190, 312, 11, 11)
	ctx.fillStyle = INK; ctx.fillText("just left", gx0 + 207, 322)

	ctx.strokeStyle = GREY
	ctx.lineWidth = 1
	ctx.setLineDash([])
	ctx.beginPath()
	ctx.moveTo(px0, py1); ctx.lineTo(px0, py0); ctx.lineTo(px1, py0)
	ctx.stroke()

	ctx.fillStyle = GREY
	ctx.font = "12px sans-serif"
	ctx.textAlign = "center"
	for (let k = 0; k <= 4; k++) ctx.fillText(fmt(T * k / 4), X(T * k / 4), py0 + 16)
	ctx.fillText("time", (px0 + px1) / 2, py0 + 36)
	ctx.textAlign = "right"
	ctx.fillText("0", px0 - 6, Y(0) + 4)
	ctx.fillText("0.5", px0 - 6, Y(0.5) + 4)
	ctx.fillText("1", px0 - 6, Y(1) + 4)

	ctx.strokeStyle = RED
	ctx.lineWidth = 1.5
	ctx.setLineDash([2, 4])
	ctx.beginPath()
	ctx.moveTo(X(tau), py0); ctx.lineTo(X(tau), py1)
	ctx.stroke()

	ctx.strokeStyle = GOLD
	ctx.lineWidth = 2
	ctx.setLineDash([6, 5])
	ctx.beginPath()
	ctx.moveTo(px0, Y(xinf)); ctx.lineTo(px1, Y(xinf))
	ctx.stroke()
	ctx.setLineDash([])

	ctx.fillStyle = INK
	ctx.font = "13px sans-serif"
	ctx.textAlign = "right"
	ctx.fillText("steady state: α/(α+β) = " + fmt(xinf), px1, xinf < 0.85 ? Y(xinf) - 8 : Y(xinf) + 18)
	ctx.textAlign = "left"
	ctx.fillStyle = RED
	ctx.fillText("1/(α+β) = " + fmt(tau), X(tau) + 6, py1 + 4)

	ctx.strokeStyle = GREY
	ctx.lineWidth = 1.5
	ctx.beginPath()
	for (let k = 0; k < hist.length; k++) {
		const hx = X(hist[k][0]), hy = Y(hist[k][1])
		if (k === 0) ctx.moveTo(hx, hy); else ctx.lineTo(hx, hy)
	}
	ctx.stroke()

	ctx.strokeStyle = NAVY
	ctx.lineWidth = 2.5
	ctx.beginPath()
	const tmax = Math.min(t, T)
	for (let k = 0; k <= 200; k++) {
		const s = tmax * k / 200
		const x = xinf * (1 - Math.exp(-s / tau))
		if (k === 0) ctx.moveTo(X(s), Y(x)); else ctx.lineTo(X(s), Y(x))
	}
	ctx.stroke()

	ctx.font = "12px sans-serif"
	ctx.textAlign = "left"
	ctx.strokeStyle = GREY; ctx.lineWidth = 1.5
	ctx.beginPath(); ctx.moveTo(px0, 318); ctx.lineTo(px0 + 24, 318); ctx.stroke()
	ctx.fillStyle = INK
	ctx.fillText("this car park", px0 + 30, 322)
	ctx.strokeStyle = NAVY; ctx.lineWidth = 2.5
	ctx.beginPath(); ctx.moveTo(px0 + 130, 318); ctx.lineTo(px0 + 154, 318); ctx.stroke()
	ctx.fillText("the equation", px0 + 160, 322)
}

let raf
function frame() {
	step()
	if (t < T) {
		t += dt
		hist.push([Math.min(t, T), count / N])
	} else {
		hold += 1
		if (hold > 150) reset()
	}
	draw()
	raf = requestAnimationFrame(frame)
}

reset()
frame()
invalidation.then(() => cancelAnimationFrame(raf))
</script>
""")

# ╔═╡ ff2cc2e2-bf69-49ec-80c9-bb3daf06d53f
md"""
**The same thing in the membrane.** 
Consider a constant voltage:

V (mV) = $(@bind ion_V Slider(-65:10:40, default = 0, show_value = true))  

channels of each type = $(@bind ion_N Slider([10, 50, 100, 200, 1000], default = 100, show_value = true))  

speed = $(@bind ion_speed Slider([0.05, 0.1, 0.25, 0.5, 1, 2], default = 1, show_value = true))
"""

# ╔═╡ 4d64c73e-bcd2-46ab-a337-3e645c073e34
begin
    Cm = 1.0                                  # μF/cm²
    gNa, gK, gL = 120.0, 36.0, 0.3            # mS/cm²
    ENa, EK, EL = 50.0, -77.0, -54.387        # mV
    kT_e = 8.314 * (273.15 + 6.3) / 96485 * 1000      # k_B T / e in mV at 6.3 °C

    ξ(u) = abs(u) < 1e-7 ? 1.0 : u / (1 - exp(-u))    # removes the 0/0 in α_m, α_n

    αm(V) = ξ((V + 40) / 10)
    βm(V) = 4.0 * exp(-(V + 65) / 18)
    αh(V) = 0.07 * exp(-(V + 65) / 20)
    βh(V) = 1 / (1 + exp(-(V + 35) / 10))
    αn(V) = 0.1 * ξ((V + 55) / 10)
    βn(V) = 0.125 * exp(-(V + 65) / 80)

    xinf(α, β, V) = α(V) / (α(V) + β(V))
    tau(α, β, V)  = 1 / (α(V) + β(V))

    V_rest = -65.0
    m_rest = xinf(αm, βm, V_rest)
    h_rest = xinf(αh, βh, V_rest)
    n_rest = xinf(αn, βn, V_rest)
    rest_state = [V_rest, m_rest, h_rest, n_rest]
end

# ╔═╡ c626485c-2153-416a-94a9-80cd8f23b0d3
HTML("""
<div style="text-align:center">
<canvas width="1720" height="680" style="width:100%; max-width:860px;"></canvas>
</div>
<script>
const V = $(ion_V), N = $(ion_N), speed = $(ion_speed)
const aM = $(αm(ion_V)), bM = $(βm(ion_V))
const aH = $(αh(ion_V)), bH = $(βh(ion_V))
const aN = $(αn(ion_V)), bN = $(βn(ion_V))
const m0 = $(m_rest), h0 = $(h_rest), n0 = $(n_rest)

const canvas = currentScript.previousElementSibling.querySelector("canvas")
const ctx = canvas.getContext("2d")
ctx.scale(2, 2)

const W = 860, H = 340
const BG = "#F1F7EE", NAVY = "#1E4D2B", RED = "#D1495B", TEAL = "#00798C", GOLD = "#EDAE49"
const GREY = "#8A9A8C", INK = "#1F2D24"
const NA_CLOSED = "#E9B7BE", NA_INACT = "#7A2533", K_CLOSED = "#A9D3D9"
const M_THIN = "#E3A0AA", H_THIN = "#F3D59B", N_THIN = "#7FBFC8"

const mInf = aM / (aM + bM), tm = 1 / (aM + bM)
const hInf = aH / (aH + bH), th = 1 / (aH + bH)
const nInf = aN / (aN + bN), tn = 1 / (aN + bN)
const mEq = (s) => mInf + (m0 - mInf) * Math.exp(-s / tm)
const hEq = (s) => hInf + (h0 - hInf) * Math.exp(-s / th)
const nEq = (s) => nInf + (n0 - nInf) * Math.exp(-s / tn)

const T = 12
const dtFrame = T * speed / 480
const nsub = Math.ceil(dtFrame / 0.01)
const dts = dtFrame / nsub

const px0 = 470, px1 = 830, py0 = 280, py1 = 50
const X = (t) => px0 + (px1 - px0) * t / T
const Y = (x) => py0 + (py1 - py0) * x

const pitch = 180 / N
const slot = Math.max(1.2, pitch * 0.65)
const naX = (i) => 20 + (i + 0.175) * pitch
const kX = (i) => 210 + (i + 0.175) * pitch

const ambNa = [], ambK = []
for (let i = 0; i < 40; i++) {
	ambNa.push({ x: 30 + Math.random() * 350, y: 52 + Math.random() * 80, p: Math.random() * 6.28 })
	ambK.push({ x: 30 + Math.random() * 350, y: 220 + Math.random() * 72, p: Math.random() * 6.28 })
}

let mg, hg, ng, t, hist, hold, naP, kP, tick = 0

function fill(arr, p) { for (let i = 0; i < arr.length; i++) arr[i] = Math.random() < p ? 1 : 0 }

function flip(arr, a, b) {
	for (let i = 0; i < arr.length; i++) {
		const r = Math.random()
		if (arr[i]) { if (r < b * dts) arr[i] = 0 }
		else { if (r < a * dts) arr[i] = 1 }
	}
}

function mean(arr) {
	let s = 0
	for (let i = 0; i < arr.length; i++) s += arr[i]
	return s / arr.length
}

const naOpen = (i) => mg[3 * i] && mg[3 * i + 1] && mg[3 * i + 2] && hg[i]
const kOpen = (i) => ng[4 * i] && ng[4 * i + 1] && ng[4 * i + 2] && ng[4 * i + 3]

function reset() {
	mg = new Uint8Array(3 * N); hg = new Uint8Array(N); ng = new Uint8Array(4 * N)
	fill(mg, m0); fill(hg, h0); fill(ng, n0)
	t = 0
	hist = [[0, mean(mg), mean(hg), mean(ng)]]
	hold = 0
	naP = []; kP = []
}

function drawMembrane() {
	ctx.fillStyle = RED
	for (const a of ambNa) {
		ctx.beginPath()
		ctx.arc(a.x + 2 * Math.sin(a.p + tick * 0.08), a.y + 2 * Math.cos(a.p + tick * 0.06), 3, 0, 6.2832)
		ctx.fill()
	}
	ctx.fillStyle = TEAL
	for (const a of ambK) {
		ctx.fillRect(a.x + 2 * Math.sin(a.p + tick * 0.07) - 3, a.y + 2 * Math.cos(a.p + tick * 0.05) - 3, 6, 6)
	}

	ctx.fillStyle = NAVY
	ctx.fillRect(20, 150, 370, 50)
	for (let i = 0; i < N; i++) {
		const open = naOpen(i)
		ctx.fillStyle = open ? BG : (hg[i] ? NA_CLOSED : NA_INACT)
		ctx.fillRect(naX(i), 150, slot, 50)
		if (open && Math.random() < 0.15) naP.push({ x: naX(i) + slot / 2, y: 142 })
	}
	for (let i = 0; i < N; i++) {
		const open = kOpen(i)
		ctx.fillStyle = open ? BG : K_CLOSED
		ctx.fillRect(kX(i), 150, slot, 50)
		if (open && Math.random() < 0.15) kP.push({ x: kX(i) + slot / 2, y: 208 })
	}

	const keepNa = []
	ctx.fillStyle = RED
	for (const p of naP) {
		p.y += 2.5
		if (p.y < 300) {
			ctx.globalAlpha = p.y > 205 ? Math.max(0, 1 - (p.y - 205) / 95) : 1
			ctx.beginPath(); ctx.arc(p.x, p.y, 3, 0, 6.2832); ctx.fill()
			keepNa.push(p)
		}
	}
	naP = keepNa

	const keepK = []
	ctx.fillStyle = TEAL
	for (const p of kP) {
		p.y -= 2.5
		if (p.y > 50) {
			ctx.globalAlpha = p.y < 145 ? Math.max(0, (p.y - 50) / 95) : 1
			ctx.fillRect(p.x - 3, p.y - 3, 6, 6)
			keepK.push(p)
		}
	}
	kP = keepK
	ctx.globalAlpha = 1

	ctx.fillStyle = GREY
	ctx.font = "12px sans-serif"
	ctx.textAlign = "right"
	ctx.fillText("outside", 390, 145)
	ctx.fillText("inside", 390, 213)
}

function drawCurve(fn, colour) {
	ctx.strokeStyle = colour
	ctx.lineWidth = 2.5
	ctx.beginPath()
	const tmax = Math.min(t, T)
	for (let k = 0; k <= 300; k++) {
		const s = tmax * k / 300
		if (k === 0) ctx.moveTo(X(s), Y(fn(s))); else ctx.lineTo(X(s), Y(fn(s)))
	}
	ctx.stroke()
}

function drawHist(col, colour) {
	ctx.strokeStyle = colour
	ctx.lineWidth = 1.5
	ctx.beginPath()
	for (let k = 0; k < hist.length; k++) {
		const hx = X(hist[k][0]), hy = Y(hist[k][col])
		if (k === 0) ctx.moveTo(hx, hy); else ctx.lineTo(hx, hy)
	}
	ctx.stroke()
}

function legendItem(x, colour, label) {
	ctx.strokeStyle = colour; ctx.lineWidth = 2.5
	ctx.beginPath(); ctx.moveTo(x, 328); ctx.lineTo(x + 20, 328); ctx.stroke()
	ctx.fillStyle = INK
	ctx.fillText(label, x + 26, 332)
}

function draw() {
	ctx.fillStyle = BG
	ctx.fillRect(0, 0, W, H)

	ctx.fillStyle = NAVY
	ctx.font = "600 15px sans-serif"
	ctx.textAlign = "left"
	ctx.fillText("Membrane held at " + V + " mV", 20, 26)
	ctx.fillText("Gate variables m, h, n", px0, 26)
	ctx.font = "13px sans-serif"
	ctx.fillStyle = INK
	ctx.textAlign = "right"
	ctx.fillText("Na⁺ channels | K⁺ channels", 390, 26)

	drawMembrane()

	ctx.textAlign = "left"
	ctx.font = "12px sans-serif"
	ctx.fillStyle = RED; ctx.beginPath(); ctx.arc(26, 318, 4, 0, 6.2832); ctx.fill()
	ctx.fillStyle = INK; ctx.fillText("Na⁺ flows in", 36, 322)
	ctx.fillStyle = TEAL; ctx.fillRect(122, 313, 9, 9)
	ctx.fillStyle = INK; ctx.fillText("K⁺ flows out", 137, 322)
	ctx.fillStyle = NA_INACT; ctx.fillRect(228, 313, 9, 9)
	ctx.fillStyle = INK; ctx.fillText("Na⁺ channel inactivated", 243, 322)

	ctx.strokeStyle = GREY
	ctx.lineWidth = 1
	ctx.beginPath()
	ctx.moveTo(px0, py1); ctx.lineTo(px0, py0); ctx.lineTo(px1, py0)
	ctx.stroke()
	ctx.fillStyle = GREY
	ctx.font = "12px sans-serif"
	ctx.textAlign = "center"
	for (let k = 0; k <= 4; k++) ctx.fillText(String(3 * k), X(3 * k), py0 + 16)
	ctx.fillText("time after the step (ms)", (px0 + px1) / 2, py0 + 34)
	ctx.textAlign = "right"
	ctx.fillText("0", px0 - 6, Y(0) + 4)
	ctx.fillText("0.5", px0 - 6, Y(0.5) + 4)
	ctx.fillText("1", px0 - 6, Y(1) + 4)

	drawHist(1, M_THIN)
	drawHist(2, H_THIN)
	drawHist(3, N_THIN)
	drawCurve(mEq, RED)
	drawCurve(hEq, GOLD)
	drawCurve(nEq, TEAL)

	ctx.textAlign = "left"
	ctx.font = "12px sans-serif"
	legendItem(px0, RED, "m")
	legendItem(px0 + 60, GOLD, "h")
	legendItem(px0 + 120, TEAL, "n")
	ctx.fillStyle = GREY
	ctx.fillText("thin lines: the gates on the left", px0 + 185, 332)
}

let raf
function frame() {
	tick += 1
	for (let s = 0; s < nsub; s++) { flip(mg, aM, bM); flip(hg, aH, bH); flip(ng, aN, bN) }
	if (t < T) {
		t += dtFrame
		hist.push([Math.min(t, T), mean(mg), mean(hg), mean(ng)])
	} else {
		hold += 1
		if (hold > 150) reset()
	}
	draw()
	raf = requestAnimationFrame(frame)
}

reset()
frame()
invalidation.then(() => cancelAnimationFrame(raf))
</script>
""")

# ╔═╡ 73cf67d9-93e2-49d7-9ee4-4aeb888dc618
HTML("""
<div style="text-align:center">
<canvas width="1720" height="680" style="width:100%; max-width:860px;"></canvas>
</div>
<script>
const V = $(ion_V), N = $(ion_N), speed = $(ion_speed)
const aM = $(αm(ion_V)), bM = $(βm(ion_V))
const aH = $(αh(ion_V)), bH = $(βh(ion_V))
const aN = $(αn(ion_V)), bN = $(βn(ion_V))
const m0 = $(m_rest), h0 = $(h_rest), n0 = $(n_rest)

const canvas = currentScript.previousElementSibling.querySelector("canvas")
const ctx = canvas.getContext("2d")
ctx.scale(2, 2)

const W = 860, H = 340
const BG = "#F1F7EE", NAVY = "#1E4D2B", RED = "#D1495B", TEAL = "#00798C"
const GREY = "#8A9A8C", INK = "#1F2D24"
const NA_CLOSED = "#E9B7BE", NA_INACT = "#7A2533", K_CLOSED = "#A9D3D9"
const NA_THIN = "#E3A0AA", K_THIN = "#7FBFC8"

const mInf = aM / (aM + bM), tm = 1 / (aM + bM)
const hInf = aH / (aH + bH), th = 1 / (aH + bH)
const nInf = aN / (aN + bN), tn = 1 / (aN + bN)
const naEq = (s) => Math.pow(mInf + (m0 - mInf) * Math.exp(-s / tm), 3) * (hInf + (h0 - hInf) * Math.exp(-s / th))
const kEq = (s) => Math.pow(nInf + (n0 - nInf) * Math.exp(-s / tn), 4)

const T = 12
const dtFrame = T * speed / 480
const nsub = Math.ceil(dtFrame / 0.01)
const dts = dtFrame / nsub

const px0 = 470, px1 = 830, py0 = 280, py1 = 50
const X = (t) => px0 + (px1 - px0) * t / T
const Y = (x) => py0 + (py1 - py0) * x

const pitch = 180 / N
const slot = Math.max(1.2, pitch * 0.65)
const naX = (i) => 20 + (i + 0.175) * pitch
const kX = (i) => 210 + (i + 0.175) * pitch

const ambNa = [], ambK = []
for (let i = 0; i < 40; i++) {
	ambNa.push({ x: 30 + Math.random() * 350, y: 52 + Math.random() * 80, p: Math.random() * 6.28 })
	ambK.push({ x: 30 + Math.random() * 350, y: 220 + Math.random() * 72, p: Math.random() * 6.28 })
}

let mg, hg, ng, t, hist, hold, naP, kP, tick = 0

function fill(arr, p) { for (let i = 0; i < arr.length; i++) arr[i] = Math.random() < p ? 1 : 0 }

function flip(arr, a, b) {
	for (let i = 0; i < arr.length; i++) {
		const r = Math.random()
		if (arr[i]) { if (r < b * dts) arr[i] = 0 }
		else { if (r < a * dts) arr[i] = 1 }
	}
}

const naOpen = (i) => mg[3 * i] && mg[3 * i + 1] && mg[3 * i + 2] && hg[i]
const kOpen = (i) => ng[4 * i] && ng[4 * i + 1] && ng[4 * i + 2] && ng[4 * i + 3]

function fractions() {
	let a = 0, b = 0
	for (let i = 0; i < N; i++) { if (naOpen(i)) a += 1; if (kOpen(i)) b += 1 }
	return [a / N, b / N]
}

function reset() {
	mg = new Uint8Array(3 * N); hg = new Uint8Array(N); ng = new Uint8Array(4 * N)
	fill(mg, m0); fill(hg, h0); fill(ng, n0)
	t = 0
	const f = fractions()
	hist = [[0, f[0], f[1]]]
	hold = 0
	naP = []; kP = []
}

function drawMembrane() {
	ctx.fillStyle = RED
	for (const a of ambNa) {
		ctx.beginPath()
		ctx.arc(a.x + 2 * Math.sin(a.p + tick * 0.08), a.y + 2 * Math.cos(a.p + tick * 0.06), 3, 0, 6.2832)
		ctx.fill()
	}
	ctx.fillStyle = TEAL
	for (const a of ambK) {
		ctx.fillRect(a.x + 2 * Math.sin(a.p + tick * 0.07) - 3, a.y + 2 * Math.cos(a.p + tick * 0.05) - 3, 6, 6)
	}

	ctx.fillStyle = NAVY
	ctx.fillRect(20, 150, 370, 50)
	for (let i = 0; i < N; i++) {
		const open = naOpen(i)
		ctx.fillStyle = open ? BG : (hg[i] ? NA_CLOSED : NA_INACT)
		ctx.fillRect(naX(i), 150, slot, 50)
		if (open && Math.random() < 0.15) naP.push({ x: naX(i) + slot / 2, y: 142 })
	}
	for (let i = 0; i < N; i++) {
		const open = kOpen(i)
		ctx.fillStyle = open ? BG : K_CLOSED
		ctx.fillRect(kX(i), 150, slot, 50)
		if (open && Math.random() < 0.15) kP.push({ x: kX(i) + slot / 2, y: 208 })
	}

	const keepNa = []
	ctx.fillStyle = RED
	for (const p of naP) {
		p.y += 2.5
		if (p.y < 300) {
			ctx.globalAlpha = p.y > 205 ? Math.max(0, 1 - (p.y - 205) / 95) : 1
			ctx.beginPath(); ctx.arc(p.x, p.y, 3, 0, 6.2832); ctx.fill()
			keepNa.push(p)
		}
	}
	naP = keepNa

	const keepK = []
	ctx.fillStyle = TEAL
	for (const p of kP) {
		p.y -= 2.5
		if (p.y > 50) {
			ctx.globalAlpha = p.y < 145 ? Math.max(0, (p.y - 50) / 95) : 1
			ctx.fillRect(p.x - 3, p.y - 3, 6, 6)
			keepK.push(p)
		}
	}
	kP = keepK
	ctx.globalAlpha = 1

	ctx.fillStyle = GREY
	ctx.font = "12px sans-serif"
	ctx.textAlign = "right"
	ctx.fillText("outside", 390, 145)
	ctx.fillText("inside", 390, 213)
}

function drawCurve(fn, colour, width) {
	ctx.strokeStyle = colour
	ctx.lineWidth = width
	ctx.beginPath()
	const tmax = Math.min(t, T)
	for (let k = 0; k <= 300; k++) {
		const s = tmax * k / 300
		if (k === 0) ctx.moveTo(X(s), Y(fn(s))); else ctx.lineTo(X(s), Y(fn(s)))
	}
	ctx.stroke()
}

function drawHist(col, colour) {
	ctx.strokeStyle = colour
	ctx.lineWidth = 1.5
	ctx.beginPath()
	for (let k = 0; k < hist.length; k++) {
		const hx = X(hist[k][0]), hy = Y(hist[k][col])
		if (k === 0) ctx.moveTo(hx, hy); else ctx.lineTo(hx, hy)
	}
	ctx.stroke()
}

function draw() {
	ctx.fillStyle = BG
	ctx.fillRect(0, 0, W, H)

	ctx.fillStyle = NAVY
	ctx.font = "600 15px sans-serif"
	ctx.textAlign = "left"
	ctx.fillText("Membrane held at " + V + " mV", 20, 26)
	ctx.fillText("Fraction of channels open", px0, 26)
	ctx.font = "13px sans-serif"
	ctx.fillStyle = INK
	ctx.textAlign = "right"
	ctx.fillText("Na⁺ channels | K⁺ channels", 390, 26)

	drawMembrane()

	ctx.textAlign = "left"
	ctx.font = "12px sans-serif"
	ctx.fillStyle = RED; ctx.beginPath(); ctx.arc(26, 318, 4, 0, 6.2832); ctx.fill()
	ctx.fillStyle = INK; ctx.fillText("Na⁺ flows in", 36, 322)
	ctx.fillStyle = TEAL; ctx.fillRect(122, 313, 9, 9)
	ctx.fillStyle = INK; ctx.fillText("K⁺ flows out", 137, 322)
	ctx.fillStyle = NA_INACT; ctx.fillRect(228, 313, 9, 9)
	ctx.fillStyle = INK; ctx.fillText("Na⁺ channel inactivated", 243, 322)

	ctx.strokeStyle = GREY
	ctx.lineWidth = 1
	ctx.beginPath()
	ctx.moveTo(px0, py1); ctx.lineTo(px0, py0); ctx.lineTo(px1, py0)
	ctx.stroke()
	ctx.fillStyle = GREY
	ctx.font = "12px sans-serif"
	ctx.textAlign = "center"
	for (let k = 0; k <= 4; k++) ctx.fillText(String(3 * k), X(3 * k), py0 + 16)
	ctx.fillText("time after the step (ms)", (px0 + px1) / 2, py0 + 34)
	ctx.textAlign = "right"
	ctx.fillText("0", px0 - 6, Y(0) + 4)
	ctx.fillText("0.5", px0 - 6, Y(0.5) + 4)
	ctx.fillText("1", px0 - 6, Y(1) + 4)

	drawHist(1, NA_THIN)
	drawHist(2, K_THIN)
	drawCurve(naEq, RED, 2.5)
	drawCurve(kEq, TEAL, 2.5)

	ctx.textAlign = "left"
	ctx.font = "12px sans-serif"
	ctx.strokeStyle = RED; ctx.lineWidth = 2.5
	ctx.beginPath(); ctx.moveTo(px0, 328); ctx.lineTo(px0 + 22, 328); ctx.stroke()
	ctx.fillStyle = INK; ctx.fillText("Na⁺: m³h", px0 + 28, 332)
	ctx.strokeStyle = TEAL
	ctx.beginPath(); ctx.moveTo(px0 + 105, 328); ctx.lineTo(px0 + 127, 328); ctx.stroke()
	ctx.fillText("K⁺: n⁴", px0 + 133, 332)
	ctx.fillStyle = GREY
	ctx.fillText("thin lines: these channels", px0 + 200, 332)
}

let raf
function frame() {
	tick += 1
	for (let s = 0; s < nsub; s++) { flip(mg, aM, bM); flip(hg, aH, bH); flip(ng, aN, bN) }
	if (t < T) {
		t += dtFrame
		const f = fractions()
		hist.push([Math.min(t, T), f[0], f[1]])
	} else {
		hold += 1
		if (hold > 150) reset()
	}
	draw()
	raf = requestAnimationFrame(frame)
}

reset()
frame()
invalidation.then(() => cancelAnimationFrame(raf))
</script>
""")

# ╔═╡ 98584f3b-18c3-4c5c-bd19-c57dd7769862
md"""
```math
\frac{dx}{dt} = \frac{x_\infty - x}{\tau}, \qquad
x_\infty = \frac{\alpha}{\alpha+\beta}, \qquad
\tau = \frac{1}{\alpha+\beta}
```

!!! note "Two knobs"
    The **ratio** of the rates sets *how many* gates are open. The **sum** sets *how fast* they get there.
"""

# ╔═╡ 20914edd-2067-498e-9731-e82aa9131e11
md"""
Note:
There are of order $10^8$ sodium channels per mm of the squid giant axon.
"""

# ╔═╡ 17729d5a-4a95-4b5f-b5df-6d6bad42dc13
md"""
## 4. What causes excitability
"""

# ╔═╡ e82c6d16-4ba6-438c-960e-b6ca52ad79a1
let
    fig_path = "Figure 5 - Action Potential.png"
    fig_src = "data:image/png;base64," * base64encode(read(fig_path))

    flowbox(n, title, body) = @htl("""
    <div style="border:1.5px solid #1E4D2B; border-radius:10px; background:#FFFFFF;
                padding:6px 14px 0px 14px; font-size:15px;">
      <div style="font-weight:600; color:#1E4D2B;">$(n). $(title)</div>
      $(body)
    </div>""")

    down = @htl("""<div style="text-align:center; font-size:20px; color:#7FA650; line-height:1.1;">↓</div>""")

    phase(name, boxes...) = @htl("""
    <div style="flex:1; min-width:0;">
      <div style="text-align:center; font-weight:600; color:#4E8A3E; margin-bottom:6px;">$(name)</div>
      $(join_boxes(boxes))
    </div>""")

    join_boxes(boxes) = @htl("$([i == 1 ? b : @htl("$(down)$(b)") for (i, b) in enumerate(boxes)])")

    side = @htl("""<div style="align-self:center; font-size:26px; color:#7FA650;">→</div>""")

    s1 = flowbox(1, "A stimulus raises V", md"""
    Injected current adds charge to the membrane.
    """)
    s2 = flowbox(2, "m gates respond first", md"""
    Higher ``V`` raises ``\alpha_m``, lowers ``\beta_m``. Within ~0.2 ms Na⁺ flows **in**.
    """)
    s3 = flowbox(3, "Positive feedback", md"""
    Na⁺ in → ``V`` rises → more ``m`` gates open → more Na⁺ in.
    """)

    s4 = flowbox(4, "Two currents compete", md"""
    - **Na⁺ in:** grows *steeply* with ``V`` (``m^3``)
    - **K⁺, leak out:** grow *in proportion* to ``V``

    **Threshold:** where they are equal.
    """)
    s5 = flowbox(5, "Unstable balance", md"""
    - **Below:** outflow wins → back to rest.
    - **Above:** inflow wins → runaway to ``E_{Na}``.

    0.02 mV more stimulus → 90 mV more response.
    """)

    s6 = flowbox(6, "Slow gates catch up", md"""
    After ~1 ms, ``h`` closes (Na⁺ off) and ``n`` opens (K⁺ **out**). ``V`` falls below rest.
    """)
    s7 = flowbox(7, "Reset", md"""
    At low ``V``, ``h`` reopens and ``n`` closes over a few ms. Until then, no new spike.
    """)

    @htl("""
    <div style="max-width:1100px; margin:0 auto;">
      <div style="text-align:center; margin-bottom:14px;">
        <img src=$(fig_src) style="width:100%; max-width:500px; border-radius:8px;">
      </div>
      <div style="display:flex; gap:10px; align-items:flex-start;">
        $(phase("Rise", s1, s2, s3))
        $(side)
        $(phase("Threshold", s4, s5))
        $(side)
        $(phase("Fall and recovery", s6, s7))
      </div>
    </div>
    """)
end

# ╔═╡ 04c87bb0-7717-4c02-b4fb-b99f8f0de1c1
md"""
Note: At rest, due to the properties of α and β for m, h, n, the membrane is much more permeable for K compared to Na --> overall equilibrium voltage is closer to the K equilibrium 
"""

# ╔═╡ afd504df-d8ba-4d52-b736-cadf017b2a6e
md"""
!!! note "Summary:"
    **Fast** positive feedback (``m``) creates the spike. \
    **Slow** negative feedback (``h``, ``n``) ends it. The steepness and the speeds are set by ``\alpha(V)`` and ``\beta(V)``.
"""

# ╔═╡ a2bad076-aee1-409a-bae7-5dcd9a76fdce
begin
    function hh_rhs(u, I; km = 1.0)
        V, m, h, n = u
        dV = (I - gNa * m^3 * h * (V - ENa) - gK * n^4 * (V - EK) - gL * (V - EL)) / Cm
        dm = km * (αm(V) * (1 - m) - βm(V) * m)
        dh = αh(V) * (1 - h) - βh(V) * h
        dn = αn(V) * (1 - n) - βn(V) * n
        [dV, dm, dh, dn]
    end

    function simulate(Iinj; T = 50.0, dt = 0.01, u0 = rest_state, km = 1.0)
        ts = 0:dt:T
        U = zeros(length(ts), 4)
        u = float.(collect(u0))
        for (k, t) in enumerate(ts)
            U[k, :] .= u
            k1 = hh_rhs(u, Iinj(t); km = km)
            k2 = hh_rhs(u .+ (dt / 2) .* k1, Iinj(t + dt / 2); km = km)
            k3 = hh_rhs(u .+ (dt / 2) .* k2, Iinj(t + dt / 2); km = km)
            k4 = hh_rhs(u .+ dt .* k3, Iinj(t + dt); km = km)
            u = u .+ (dt / 6) .* (k1 .+ 2 .* k2 .+ 2 .* k3 .+ k4)
        end
        ts, U
    end
end

# ╔═╡ 8ba955b0-3248-4a35-89ee-26417ce2bdfa
begin
    function spike_stats(ts, V)
        spikes = [k for k in 2:length(V) if V[k-1] < -20 <= V[k] && ts[k] > 50]
        rate = length(spikes) >= 2 ? 1000 / mean(diff(ts[spikes])) : 0.0
        peak = rate > 0 ? maximum(V[ts .> 50]) : NaN
        rate, peak
    end

    function stats_for(I)
        ts, U = simulate(t -> I; T = 150.0)
        spike_stats(ts, U[:, 1])
    end

    sweep_I = 0:2:60
    sweep = stats_for.(sweep_I)
    nothing
end

# ╔═╡ 7fc2a5f2-fa66-402f-bea7-0a6ff90fc330
md"""
steady stimulus current (μA/cm²) = $(@bind stim_I Slider(0:1:20, default = 10, show_value = true))
"""

# ╔═╡ 56b16a0e-fd18-4133-bca1-50e736355240
let
    ts, U = simulate(t -> stim_I; T = 150.0)
    rate, peak = spike_stats(ts, U[:, 1])
    summary = rate > 0 ? "$(round(Int, rate)) spikes per second" : "no repetitive firing"

    p1 = plot(ts, U[:, 1], color = NAVY, label = "", xlabel = "time (ms)", ylabel = "V (mV)",
              ylims = (-85, 60), title = "stimulus = $(stim_I) μA/cm²:  $(summary)", titlefontsize = 11)

    p2 = plot(sweep_I, first.(sweep), color = TEAL, marker = :circle, label = "",
              xlabel = "stimulus current (μA/cm²)", ylabel = "spikes per second",
              xlims = (0, 25),
              title = "frequency grows", titlefontsize = 11)
    vline!(p2, [stim_I], color = GOLD, linestyle = :dash, label = "")

    p3 = plot(sweep_I, last.(sweep), color = RED, marker = :circle, label = "",
              xlabel = "stimulus current (μA/cm²)", ylabel = "spike peak (mV)",
              xlims = (0, 25),
              ylims = (-85, 60), title = "amplitude does not", titlefontsize = 11)
    vline!(p3, [stim_I], color = GOLD, linestyle = :dash, label = "")

    plot(p1, p2, p3, layout = @layout([a; b c]), size = (860, 600))
end

# ╔═╡ a1d51917-33b8-4edd-9f4d-6effba0a4a1c
md"""
!!! note "Stronger stimulus: more spikes, not bigger spikes"
    - **Spike size** is set by the neuron: once threshold is crossed, Na⁺ feedback drives ``V`` toward ``E_{Na}`` regardless of the stimulus.
    - **Spike rate** is set by the stimulus: a larger current recharges the membrane to threshold sooner after each reset.

    The neuron signals intensity by *how often* it fires, not *how strongly*.
"""

# ╔═╡ df79f758-2923-472e-962f-57c1149ef16e
md"""
## 5. ``\alpha(V)`` and ``\beta(V)``
"""

# ╔═╡ 479338b7-ae17-49c5-a96f-dd7ab1829dc8
md"""
**Why they matter.** \
The capacitor, batteries and gates are generic. Excitability comes from these six functions (α and β for each of m, n, h):

- **ratio** ``\;\alpha/(\alpha+\beta)\;`` → how many gates are open → **threshold**
- **sum** ``\;\alpha+\beta\;`` → how fast gates respond → **spike and reset**

**Do they differ between neurons?** Yes: their functions are determined by properties of the *channel protein*.

| What varies | Effect |
|:--|:--|
| channel type | each has its own ``\alpha(V)``, ``\beta(V)`` (fast K⁺ channels → hundreds of spikes per second) |
| channel density ``\bar g`` | stronger or weaker currents |
| temperature | rates roughly triple per 10 °C |

**Same equations, different functions:** squid axon, cortical neuron, heart cell.
"""

# ╔═╡ 0bc7f4ab-9c00-4828-861d-81b373890030
let
    img(name) = "data:image/png;base64," * base64encode(read(joinpath(@__DIR__, name)))

    HTML("""
    <div style="display:flex; gap:24px; justify-content:center; align-items:flex-start;">
      <div style="text-align:center;">
        <img src="$(img("Figure 3 - Hodgkin + Huxley.png"))" style="height:260px;">
        <div style="font-size:14px; color:#1E4D2B;">Hodgkin and Huxley</div>
      </div>
      <div style="text-align:center;">
        <img src="$(img("Figure 4 - Squid Giant Axon.png"))" style="height:260px;">
        <div style="font-size:14px; color:#1E4D2B;">The squid giant axon</div>
      </div>
    </div>
    """)
end

# ╔═╡ 64f7f7ba-05ac-4511-9df5-00af4e6bc90c
md"""
**How Hodgkin and Huxley found them**

1. **The preparation.** The squid giant axon is about half a millimetre across, wide enough to thread an electrode *inside* it.
2. **The voltage clamp** (invented by Kenneth Cole, 1947). A feedback circuit holds ``V`` fixed and records the current needed to keep it there. With ``V`` fixed, ``\alpha`` and ``\beta`` are constants, so each gate relaxes as a simple exponential.
3. **Separating the ions.** Replacing the sodium outside the axon with an ion that cannot pass leaves only the K⁺ current.
4. **Fitting.** Each clamp voltage gives a steady level and a time constant, hence one value of ``\alpha`` and one of ``\beta``. Smooth formulas were fitted through these points.

The experiments took about **three weeks** in the summer of 1949. The analysis took **two years**.
"""

# ╔═╡ 0fee4e9a-5fde-45b2-912a-dcddb128f599
md"""
!!! tip "Fun facts"
    - **1939:** Hodgkin (25) and Huxley (21) make the first recording from *inside* a nerve cell. Three weeks later the Second World War begins, and the work stops for seven years.
    - **1951:** the equations are ready, but Cambridge's computer is out of action for six months. Huxley solves them on a **hand-cranked mechanical calculator**: 8 hours for one spike, three weeks for a travelling one.
    - **The payoff:** the equations predict the impulse travels at **18.8 m/s**. Measured: **21.2 m/s**. Speed was never fitted.
    - When an early computer later (SEAC = Standards Eastern Automatic Computer) computed a spike in 30 minutes, Kenneth Cole rated it at **"16 Huxley power"**.
"""

# ╔═╡ 0ebf8974-339b-4e6e-aabe-be6aafbdb7c9
md"""
I wonder what if he had LLM...
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
Base64 = "2a0f44e3-6c83-55bd-87e4-b1978d98bd5f"
HypertextLiteral = "ac1192a8-f4b3-4bfe-ba22-af5b92cd3ab2"
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
Random = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"

[compat]
HypertextLiteral = "~1.0.0"
Plots = "~1.41.7"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.0"
manifest_format = "2.1"
project_hash = "aca484e8fe33d64f6c7b0ae084921a44499937a4"

[[deps.AbstractPlutoDingetjes]]
git-tree-sha1 = "e71ee7b4aa06b045259a7d6101e1cb45ad140bce"
registries = "General"
uuid = "6e696c72-6542-2067-7265-42206c756150"
version = "1.4.1"

[[deps.AliasTables]]
deps = ["PtrArrays", "Random"]
git-tree-sha1 = "9876e1e164b144ca45e9e3198d0b689cadfed9ff"
registries = "General"
uuid = "66dad0bd-aa9a-41b7-9441-69ab47430ed8"
version = "1.1.3"

[[deps.ArgTools]]
uuid = "0dad84c5-d112-42e6-8d28-ef12dabb789f"
version = "1.1.2"

[[deps.Artifacts]]
uuid = "56f22d72-fd6d-98f1-02f0-08ddc0907c33"
version = "1.11.0"

[[deps.Base64]]
uuid = "2a0f44e3-6c83-55bd-87e4-b1978d98bd5f"
version = "1.11.0"

[[deps.Bzip2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1b96ea4a01afe0ea4090c5c8039690672dd13f2e"
registries = "General"
uuid = "6e34b625-4abd-537c-b88f-471c36dfa7a0"
version = "1.0.9+0"

[[deps.Cairo_jll]]
deps = ["Artifacts", "Bzip2_jll", "CompilerSupportLibraries_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "JLLWrappers", "Libdl", "Pixman_jll", "Xorg_libXext_jll", "Xorg_libXrender_jll", "Zlib_jll", "libpng_jll"]
git-tree-sha1 = "1fa950ebc3e37eccd51c6a8fe1f92f7d86263522"
registries = "General"
uuid = "83423d85-b0ee-5818-9007-b63ccbeb887a"
version = "1.18.7+0"

[[deps.ColorSchemes]]
deps = ["ColorTypes", "ColorVectorSpace", "Colors", "FixedPointNumbers", "PrecompileTools", "Random"]
git-tree-sha1 = "b0fd3f56fa442f81e0a47815c92245acfaaa4e34"
registries = "General"
uuid = "35d6a980-a343-548e-a6ea-1d62b119f2f4"
version = "3.31.0"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "61761f58648aa7217445f24f841839b78c712232"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.3"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

[[deps.ColorVectorSpace]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Requires", "Statistics", "TensorCore"]
git-tree-sha1 = "8b3b6f87ce8f65a2b4f857528fd8d70086cd72b1"
registries = "General"
uuid = "c3611d14-8923-5661-9e6a-0046d554d3a4"
version = "0.11.0"

    [deps.ColorVectorSpace.extensions]
    SpecialFunctionsExt = "SpecialFunctions"

    [deps.ColorVectorSpace.weakdeps]
    SpecialFunctions = "276daf66-3868-5448-9aa4-cd146d93841b"

[[deps.Colors]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Reexport"]
git-tree-sha1 = "291665b547f137df070e4dd83e432b5fee8cc4a0"
registries = "General"
uuid = "5ae59095-9a9b-59fe-a467-6f913c188581"
version = "0.13.2"

[[deps.CompilerSupportLibraries_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "e66e0078-7015-5450-92f7-15fbd957f2ae"
version = "1.5.5+2"

[[deps.Contour]]
git-tree-sha1 = "439e35b0b36e2e5881738abc8857bd92ad6ff9a8"
registries = "General"
uuid = "d38c429a-6771-53c6-b99e-75d170b6e991"
version = "0.6.3"

[[deps.DataAPI]]
git-tree-sha1 = "abe83f3a2f1b857aac70ef8b269080af17764bbe"
registries = "General"
uuid = "9a962f9c-6df0-11e9-0e5d-c546b8b5ee8a"
version = "1.16.0"

[[deps.DataStructures]]
deps = ["OrderedCollections"]
git-tree-sha1 = "b0bc6d2cad1fed8b7fd59a1551a991cb3d2809e6"
registries = "General"
uuid = "864edb3b-99cc-5e75-8d2d-829cb0a9cfe8"
version = "0.19.6"

[[deps.Dates]]
deps = ["Printf"]
uuid = "ade2ca70-3891-5945-98fb-dc099432e06a"
version = "1.11.0"

[[deps.Dbus_jll]]
deps = ["Artifacts", "Expat_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "473e9afc9cf30814eb67ffa5f2db7df82c3ad9fd"
registries = "General"
uuid = "ee1fde0b-3d02-5ea6-8484-8dfef6360eab"
version = "1.16.2+0"

[[deps.DelimitedFiles]]
deps = ["Mmap"]
git-tree-sha1 = "9e2f36d3c96a820c678f2f1f1782582fcf685bae"
registries = "General"
uuid = "8bb1440f-4735-579b-a4ab-409b98df4dab"
version = "1.9.1"

[[deps.DocStringExtensions]]
git-tree-sha1 = "7442a5dfe1ebb773c29cc2962a8980f47221d76c"
registries = "General"
uuid = "ffbed154-4ef7-542d-bbb7-c09d3a79fcae"
version = "0.9.5"

[[deps.Downloads]]
deps = ["ArgTools", "FileWatching", "LibCURL", "NetworkOptions"]
uuid = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
version = "1.7.0"

[[deps.EpollShim_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "8a4be429317c42cfae6a7fc03c31bad1970c310d"
registries = "General"
uuid = "2702e6a9-849d-5ed8-8c21-79e8b8f9ee43"
version = "0.0.20230411+1"

[[deps.Expat_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "2bfb1e047e2ad0a5ca94365340bde8005d637568"
registries = "General"
uuid = "2e619515-83b5-522b-bb60-26c02a35a201"
version = "2.8.4+0"

[[deps.FFMPEG]]
deps = ["FFMPEG_jll"]
git-tree-sha1 = "95ecf07c2eea562b5adbd0696af6db62c0f52560"
registries = "General"
uuid = "c87230d0-a227-11e9-1b43-d7ebe4e7570a"
version = "0.4.5"

[[deps.FFMPEG_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "JLLWrappers", "LAME_jll", "Libdl", "Ogg_jll", "OpenSSL_jll", "Opus_jll", "PCRE2_jll", "Zlib_jll", "libaom_jll", "libass_jll", "libfdk_aac_jll", "libva_jll", "libvorbis_jll", "x264_jll", "x265_jll"]
git-tree-sha1 = "7a58e45171b63ed4782f2d36fdee8713a469e6e0"
registries = "General"
uuid = "b22a6f82-2f65-5046-a5b2-351ab43fb4e5"
version = "8.1.2+0"

[[deps.FileWatching]]
uuid = "7b1f6079-737a-58dc-b8bc-7a2ca5c1b5ee"
version = "1.11.0"

[[deps.FixedPointNumbers]]
deps = ["Random", "Statistics"]
git-tree-sha1 = "59af96b98217c6ef4ae0dfe065ac7c20831d1a84"
registries = "General"
uuid = "53c48c17-4a7d-5ca2-90c5-79b7896eea93"
version = "0.8.6"

[[deps.Fontconfig_jll]]
deps = ["Artifacts", "Bzip2_jll", "Expat_jll", "FreeType2_jll", "JLLWrappers", "Libdl", "Libuuid_jll", "Zlib_jll"]
git-tree-sha1 = "f85dac9a96a01087df6e3a749840015a0ca3817d"
registries = "General"
uuid = "a3f928ae-7b40-5064-980b-68af3947d34b"
version = "2.17.1+0"

[[deps.Format]]
git-tree-sha1 = "9c68794ef81b08086aeb32eeaf33531668d5f5fc"
registries = "General"
uuid = "1fa38f19-a742-5d3f-a2b9-30dd87b9d5f8"
version = "1.3.7"

[[deps.FreeType2_jll]]
deps = ["Artifacts", "Bzip2_jll", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "70329abc09b886fd2c5d94ad2d9527639c421e3e"
registries = "General"
uuid = "d7e528f0-a631-5988-bf34-fe36492bcfd7"
version = "2.14.3+1"

[[deps.FriBidi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "7a214fdac5ed5f59a22c2d9a885a16da1c74bbc7"
registries = "General"
uuid = "559328eb-81f9-559d-9380-de523a88c83c"
version = "1.0.17+0"

[[deps.GLFW_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Libglvnd_jll", "Xorg_libXcursor_jll", "Xorg_libXi_jll", "Xorg_libXinerama_jll", "Xorg_libXrandr_jll", "libdecor_jll", "xkbcommon_jll"]
git-tree-sha1 = "64bbbb7d1499297751b536dd39c58b20750ab1db"
registries = "General"
uuid = "0656b61e-2033-5cc2-a64a-77c0f6c09b89"
version = "3.5.1+0"

[[deps.GR]]
deps = ["Artifacts", "Base64", "DelimitedFiles", "Downloads", "GR_jll", "JSON", "Libdl", "LinearAlgebra", "Preferences", "Printf", "Qt6Wayland_jll", "Random", "Serialization", "Sockets", "TOML", "Tar", "Test", "p7zip_jll"]
git-tree-sha1 = "4d777f73c46b46b8b5276206059cf8a195499314"
registries = "General"
uuid = "28b8d3ca-fb5f-59d9-8090-bfdbd6d07a71"
version = "0.73.27"

    [deps.GR.extensions]
    IJuliaExt = "IJulia"

    [deps.GR.weakdeps]
    IJulia = "7073ff75-c697-5162-941a-fcdaad2a7d2a"

[[deps.GR_jll]]
deps = ["Artifacts", "Bzip2_jll", "Cairo_jll", "FFMPEG_jll", "Fontconfig_jll", "FreeType2_jll", "GLFW_jll", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Libtiff_jll", "Pixman_jll", "Qt6Base_jll", "Zlib_jll", "libpng_jll"]
git-tree-sha1 = "f8eb8f7ba13ea75083531647fc8faeda8d541f07"
registries = "General"
uuid = "d2c73de3-f751-5644-a686-071e5b155ba9"
version = "0.73.27+0"

[[deps.GettextRuntime_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "Libdl", "Libiconv_jll"]
git-tree-sha1 = "45288942190db7c5f760f59c04495064eedf9340"
registries = "General"
uuid = "b0724c58-0f36-5564-988d-3bb0596ebc4a"
version = "0.22.4+0"

[[deps.Ghostscript_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Zlib_jll"]
git-tree-sha1 = "38044a04637976140074d0b0621c1edf0eb531fd"
registries = "General"
uuid = "61579ee1-b43e-5ca0-a5da-69d92c66a64b"
version = "9.55.1+0"

[[deps.Glib_jll]]
deps = ["Artifacts", "GettextRuntime_jll", "JLLWrappers", "Libdl", "Libffi_jll", "Libiconv_jll", "Libmount_jll", "PCRE2_jll", "Zlib_jll"]
git-tree-sha1 = "090526e65de8f69648ac156daae153de8b56df62"
registries = "General"
uuid = "7746bdde-850d-59dc-9ae8-88ece973131d"
version = "2.88.3+0"

[[deps.Graphite2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "69ffb934a5c5b7e086a0b4fee3427db2556fba6e"
registries = "General"
uuid = "3b182d85-2403-5c21-9c21-1e1f0cc25472"
version = "1.3.16+0"

[[deps.HarfBuzz_jll]]
deps = ["Artifacts", "Cairo_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "Graphite2_jll", "JLLWrappers", "Libdl", "Libffi_jll"]
git-tree-sha1 = "9d9531a9cb63a9edc33836414e82a07e81710de2"
registries = "General"
uuid = "2e76f6c2-a576-52d4-95c1-20adfe4de566"
version = "100.14004.0+0"

[[deps.Hyperscript]]
deps = ["Test"]
git-tree-sha1 = "179267cfa5e712760cd43dcae385d7ea90cc25a4"
registries = "General"
uuid = "47d2ed2b-36de-50cf-bf87-49c2cf4b8b91"
version = "0.0.5"

[[deps.HypertextLiteral]]
deps = ["Tricks"]
git-tree-sha1 = "d1a86724f81bcd184a38fd284ce183ec067d71a0"
registries = "General"
uuid = "ac1192a8-f4b3-4bfe-ba22-af5b92cd3ab2"
version = "1.0.0"

[[deps.IOCapture]]
deps = ["Logging", "Random"]
git-tree-sha1 = "0ee181ec08df7d7c911901ea38baf16f755114dc"
registries = "General"
uuid = "b5f81e59-6552-4d32-b1f0-c071b021bf89"
version = "1.0.0"

[[deps.InteractiveUtils]]
deps = ["Markdown"]
uuid = "b77e0a4c-d291-57a0-90e8-8db25a27a240"
version = "1.11.0"

[[deps.IrrationalConstants]]
git-tree-sha1 = "b2d91fe939cae05960e760110b328288867b5758"
registries = "General"
uuid = "92d709cd-6900-40b7-9082-c6be49f344b6"
version = "0.2.6"

[[deps.JLFzf]]
deps = ["REPL", "Random", "fzf_jll"]
git-tree-sha1 = "82f7acdc599b65e0f8ccd270ffa1467c21cb647b"
registries = "General"
uuid = "1019f520-868f-41f5-a6de-eb00f4b6a39c"
version = "0.1.11"

[[deps.JLLWrappers]]
deps = ["Artifacts", "Preferences"]
git-tree-sha1 = "7204148362dafe5fe6a273f855b8ccbe4df8173e"
registries = "General"
uuid = "692b3bcd-3c85-4b1f-b108-f13ce0eb3210"
version = "1.8.0"

[[deps.JSON]]
deps = ["Dates", "Logging", "Parsers", "PrecompileTools", "StructUtils", "UUIDs", "Unicode"]
git-tree-sha1 = "633b5a34494e711f694ccbc88a6e00102f10238c"
registries = "General"
uuid = "682c06a0-de6a-54ab-a142-c8b1cf79cde6"
version = "1.9.0"

    [deps.JSON.extensions]
    JSONArrowExt = ["ArrowTypes"]

    [deps.JSON.weakdeps]
    ArrowTypes = "31f734f8-188a-4ce0-8406-c8a06bd891cd"

[[deps.JpegTurbo_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "037babc10853eeb8e585418922246cb97b8e5b74"
registries = "General"
uuid = "aacddb02-875f-59d6-b918-886e6ef4fbf8"
version = "3.2.0+1"

[[deps.JuliaSyntaxHighlighting]]
deps = ["StyledStrings"]
uuid = "ac6e5ff7-fb65-4e79-a425-ec3bc9c03011"
version = "1.12.0"

[[deps.LAME_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "059aabebaa7c82ccb853dd4a0ee9d17796f7e1bc"
registries = "General"
uuid = "c1c5ebd0-6772-5130-a774-d5fcae4a789d"
version = "3.100.3+0"

[[deps.LERC_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "39bca05343661c347aae0bca57a5994a0bf4f08d"
registries = "General"
uuid = "88015f11-f218-50d7-93a8-a6af411a945d"
version = "4.2.0+0"

[[deps.LLVMOpenMP_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e5b100780d4d30d63b4618d7930d48af409c1772"
registries = "General"
uuid = "1d63c593-3942-5779-bab2-d838dc0a180e"
version = "23.1.1+0"

[[deps.LaTeXStrings]]
git-tree-sha1 = "f88f3ccef05a6a72a0cf0ed417c8fd68530f4ab2"
registries = "General"
uuid = "b964fa9f-0449-5b57-a5c2-d3ea65f4040f"
version = "1.4.1"

[[deps.Latexify]]
deps = ["Format", "Ghostscript_jll", "InteractiveUtils", "LaTeXStrings", "MacroTools", "Markdown", "OrderedCollections", "Requires"]
git-tree-sha1 = "df7566479bd64f20bd16b09960145e70160ffb3b"
registries = "General"
uuid = "23fbe1c1-3f47-55db-b15f-69d7ec21a316"
version = "0.16.12"

    [deps.Latexify.extensions]
    DataFramesExt = "DataFrames"
    SparseArraysExt = "SparseArrays"
    SymEngineExt = "SymEngine"
    TectonicExt = "tectonic_jll"

    [deps.Latexify.weakdeps]
    DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    SymEngine = "123dc426-2d89-5057-bbad-38513e3affd8"
    tectonic_jll = "d7dd28d6-a5e6-559c-9131-7eb760cdacc5"

[[deps.LibCURL]]
deps = ["LibCURL_jll", "MozillaCACerts_jll"]
uuid = "b27032c2-a3e7-50c8-80cd-2d36dbcbfd21"
version = "1.0.0"

[[deps.LibCURL_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "Zlib_jll", "Zstd_jll", "nghttp2_jll"]
uuid = "deac9b47-8bc7-5906-a0fe-35ac56dc84c0"
version = "8.18.0+1"

[[deps.LibGit2]]
deps = ["LibGit2_jll", "NetworkOptions", "Printf", "SHA"]
uuid = "76f85450-5226-5b5a-8eaa-529ad045b433"
version = "1.11.0"

[[deps.LibGit2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "PCRE2_jll", "Zlib_jll"]
uuid = "e37daf67-58a4-590a-8e99-b0245dd2ffc5"
version = "1.9.1+0"

[[deps.LibSSH2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl", "OpenSSL_jll", "Zlib_jll"]
uuid = "29816b5a-b9ab-546f-933c-edad1886dfa8"
version = "1.11.103+0"

[[deps.Libdl]]
uuid = "8f399da3-3557-5675-b5ff-fb832c97cbdb"
version = "1.11.0"

[[deps.Libffi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "c8da7e6a91781c41a863611c7e966098d783c57a"
registries = "General"
uuid = "e9f186c6-92d2-5b65-8a66-fee21dc1b490"
version = "3.4.7+0"

[[deps.Libglvnd_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll", "Xorg_libXext_jll"]
git-tree-sha1 = "d36c21b9e7c172a44a10484125024495e2625ac0"
registries = "General"
uuid = "7e76a0d4-f3c7-5321-8279-8d96eeed0f29"
version = "1.7.1+1"

[[deps.Libiconv_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "be484f5c92fad0bd8acfef35fe017900b0b73809"
registries = "General"
uuid = "94ce4f54-9a6c-5748-9c1c-f9c7231a4531"
version = "1.18.0+0"

[[deps.Libmount_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "cc3ad4faf30015a3e8094c9b5b7f19e85bdf2386"
registries = "General"
uuid = "4b2f31a3-9ecc-558c-b454-b3730dcb73e9"
version = "2.42.0+0"

[[deps.Libtiff_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "LERC_jll", "Libdl", "XZ_jll", "Zlib_jll", "Zstd_jll"]
git-tree-sha1 = "aebd334d06cee9f24cea70bd19a39749daf73881"
registries = "General"
uuid = "89763e89-9b03-5906-acba-b20f662cd828"
version = "4.7.3+0"

[[deps.Libuuid_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "d620582b1f0cbe2c72dd1d5bd195a9ce73370ab1"
registries = "General"
uuid = "38a345b3-de98-5d2b-a5d3-14cd9215e700"
version = "2.42.0+0"

[[deps.LinearAlgebra]]
deps = ["Libdl", "OpenBLAS_jll", "libblastrampoline_jll"]
uuid = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
version = "1.13.0"

[[deps.LogExpFunctions]]
deps = ["DocStringExtensions", "IrrationalConstants", "LinearAlgebra"]
git-tree-sha1 = "b85e2797b2409570e84c4de46238c0ed5f6476ae"
registries = "General"
uuid = "2ab3a3ac-af41-5b50-aa03-7779005ae688"
version = "1.0.2"

    [deps.LogExpFunctions.extensions]
    LogExpFunctionsChainRulesCoreExt = "ChainRulesCore"
    LogExpFunctionsChangesOfVariablesExt = "ChangesOfVariables"
    LogExpFunctionsInverseFunctionsExt = "InverseFunctions"

    [deps.LogExpFunctions.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    ChangesOfVariables = "9e997f8a-9a97-42d5-a9f1-ce6bfc15e2c0"
    InverseFunctions = "3587e190-3f89-42d0-90ee-14403ec27112"

[[deps.Logging]]
uuid = "56ddb016-857b-54e1-b83d-db4d58db5568"
version = "1.11.0"

[[deps.MIMEs]]
git-tree-sha1 = "c64d943587f7187e751162b3b84445bbbd79f691"
registries = "General"
uuid = "6c6e2e6c-3030-632d-7369-2d6c69616d65"
version = "1.1.0"

[[deps.MacroTools]]
git-tree-sha1 = "1e0228a030642014fe5cfe68c2c0a818f9e3f522"
registries = "General"
uuid = "1914dd2f-81c6-5fcd-8719-6d5c9610ff09"
version = "0.5.16"

[[deps.Markdown]]
deps = ["Base64", "JuliaSyntaxHighlighting", "StyledStrings"]
uuid = "d6f4376e-aef5-505a-96c1-9c027394607a"
version = "1.11.0"

[[deps.Measures]]
git-tree-sha1 = "b513cedd20d9c914783d8ad83d08120702bf2c77"
registries = "General"
uuid = "442fdcdd-2543-5da2-b0f3-8c86c306513e"
version = "0.3.3"

[[deps.Missings]]
deps = ["DataAPI"]
git-tree-sha1 = "ec4f7fbeab05d7747bdf98eb74d130a2a2ed298d"
registries = "General"
uuid = "e1d29d7a-bbdc-5cf2-9ac0-f12de2c33e28"
version = "1.2.0"

[[deps.Mmap]]
uuid = "a63ad114-7e13-5084-954f-fe012c677804"
version = "1.11.0"

[[deps.MozillaCACerts_jll]]
uuid = "14a3606d-f60d-562e-9121-12d972cd8159"
version = "2026.8.13"

[[deps.NaNMath]]
deps = ["OpenLibm_jll"]
git-tree-sha1 = "dbd2e8cd2c1c27f0b584f6661b4309609c5a685e"
registries = "General"
uuid = "77ba4419-2d1f-58cd-9bb1-8ffee604a2e3"
version = "1.1.4"

[[deps.NetworkOptions]]
uuid = "ca575930-c2e3-43a9-ace4-1e988b2c1908"
version = "1.3.0"

[[deps.Ogg_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b6aa4566bb7ae78498a5e68943863fa8b5231b59"
registries = "General"
uuid = "e7412a2a-1a6e-54c0-be00-318e2571c051"
version = "1.3.6+0"

[[deps.OpenBLAS_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "4536629a-c528-5b80-bd46-f80d51c5b363"
version = "0.3.30+0"

[[deps.OpenLibm_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "05823500-19ac-5b8b-9628-191a04bc5112"
version = "0.8.7+0"

[[deps.OpenSSL_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "458c3c95-2e84-50aa-8efc-19380b2a3a95"
version = "3.5.6+0"

[[deps.Opus_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e2bb57a313a74b8104064b7efd01406c0a50d2ff"
registries = "General"
uuid = "91d4177d-7536-5919-b921-800302f37372"
version = "1.6.1+0"

[[deps.OrderedCollections]]
git-tree-sha1 = "05f45c2e0de6259db764adbfd2f1dc6d3f8de13c"
registries = "General"
uuid = "bac558e1-5e72-5ebc-8fee-abe8a469f55d"
version = "2.0.1"

[[deps.PCRE2_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "efcefdf7-47ab-520b-bdef-62a2eaa19f15"
version = "10.46.0+0"

[[deps.Pango_jll]]
deps = ["Artifacts", "Cairo_jll", "Fontconfig_jll", "FreeType2_jll", "FriBidi_jll", "Glib_jll", "HarfBuzz_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1912a9f1b9ca55005b03ba075f8e19993583e237"
registries = "General"
uuid = "36c8627f-9965-5494-a995-c6b170f724f3"
version = "1.58.2+0"

[[deps.Parsers]]
deps = ["Dates", "PrecompileTools"]
git-tree-sha1 = "663e8b48b789916221e0765393b289ca6c88f24e"
registries = "General"
uuid = "69de0a69-1ddd-5017-9359-2bf0b02dc9f0"
version = "3.0.0"

[[deps.Pixman_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "LLVMOpenMP_jll", "Libdl"]
git-tree-sha1 = "e4a6721aa89e62e5d4217c0b21bd714263779dda"
registries = "General"
uuid = "30392449-352a-5448-841d-b1acce4e97dc"
version = "0.46.4+0"

[[deps.Pkg]]
deps = ["Artifacts", "Dates", "Downloads", "FileWatching", "LibGit2", "Libdl", "Logging", "Markdown", "Printf", "Random", "SHA", "TOML", "Tar", "UUIDs", "Zstd_jll", "p7zip_jll"]
uuid = "44cfe95a-1eb2-52ea-b672-e2afdf69b78f"
version = "1.13.0"
weakdeps = ["REPL"]

    [deps.Pkg.extensions]
    REPLExt = "REPL"

[[deps.PlotThemes]]
deps = ["PlotUtils", "Statistics"]
git-tree-sha1 = "41031ef3a1be6f5bbbf3e8073f210556daeae5ca"
registries = "General"
uuid = "ccf2f8ad-2431-5c83-bf29-c5338b663b6a"
version = "3.3.0"

[[deps.PlotUtils]]
deps = ["ColorSchemes", "Colors", "Dates", "PrecompileTools", "Printf", "Reexport", "Statistics"]
git-tree-sha1 = "f20e945b895d2009c6c28d8bbf40a5cd846f7c2f"
registries = "General"
uuid = "995b91a9-d308-5afd-9ec6-746e21dbc043"
version = "1.5.0"

[[deps.Plots]]
deps = ["Base64", "Contour", "Dates", "Downloads", "FFMPEG", "FixedPointNumbers", "GR", "JLFzf", "JSON", "LaTeXStrings", "Latexify", "LinearAlgebra", "Measures", "NaNMath", "Pkg", "PlotThemes", "PlotUtils", "PrecompileTools", "Printf", "REPL", "Random", "RecipesBase", "RecipesPipeline", "Reexport", "RelocatableFolders", "Requires", "Scratch", "Showoff", "SparseArrays", "Statistics", "StatsBase", "TOML", "UUIDs", "UnicodeFun", "Unzip"]
git-tree-sha1 = "83bd514e8ff16b5858ac54c53fa0bcf6002a3b00"
registries = "General"
uuid = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
version = "1.41.7"

    [deps.Plots.extensions]
    FileIOExt = "FileIO"
    GeometryBasicsExt = "GeometryBasics"
    IJuliaExt = "IJulia"
    ImageInTerminalExt = "ImageInTerminal"
    UnitfulExt = "Unitful"

    [deps.Plots.weakdeps]
    FileIO = "5789e2e9-d7fb-5bc7-8068-2c6fae9b9549"
    GeometryBasics = "5c1252a2-5f33-56bf-86c9-59e7332b4326"
    IJulia = "7073ff75-c697-5162-941a-fcdaad2a7d2a"
    ImageInTerminal = "d8c32880-2388-543b-8c61-d9f865259254"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[[deps.PlutoUI]]
deps = ["AbstractPlutoDingetjes", "Base64", "ColorTypes", "Dates", "Downloads", "FixedPointNumbers", "Hyperscript", "HypertextLiteral", "IOCapture", "InteractiveUtils", "Logging", "MIMEs", "Markdown", "Random", "Reexport", "URIs", "UUIDs"]
git-tree-sha1 = "e189d0623e7ce9c37389bac17e80aac3b0302e75"
registries = "General"
uuid = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
version = "0.7.83"

[[deps.PrecompileTools]]
deps = ["Preferences"]
git-tree-sha1 = "edbeefc7a4889f528644251bdb5fc9ab5348bc2c"
registries = "General"
uuid = "aea7be01-6a6a-4083-8856-8a6e6704d82a"
version = "1.3.4"

[[deps.Preferences]]
deps = ["TOML"]
git-tree-sha1 = "5005266de4bfe50e53ff44a5cb5c540b6e47a254"
registries = "General"
uuid = "21216c6a-2e73-6563-6e65-726566657250"
version = "1.6.0"

[[deps.Printf]]
deps = ["Unicode"]
uuid = "de0858da-6303-5e67-8744-51eddeeeb8d7"
version = "1.11.0"

[[deps.PtrArrays]]
git-tree-sha1 = "4fbbafbc6251b883f4d2705356f3641f3652a7fe"
registries = "General"
uuid = "43287f4e-b6f4-7ad1-bb20-aadabca52c3d"
version = "1.4.0"

[[deps.Qt6Base_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Fontconfig_jll", "Glib_jll", "JLLWrappers", "Libdl", "Libglvnd_jll", "OpenSSL_jll", "Vulkan_Loader_jll", "Xorg_libSM_jll", "Xorg_libXext_jll", "Xorg_libXrender_jll", "Xorg_libxcb_jll", "Xorg_xcb_util_cursor_jll", "Xorg_xcb_util_image_jll", "Xorg_xcb_util_keysyms_jll", "Xorg_xcb_util_renderutil_jll", "Xorg_xcb_util_wm_jll", "Zlib_jll", "libinput_jll", "xkbcommon_jll"]
git-tree-sha1 = "144895f6166994730ee7ff8113b981fc360638f1"
registries = "General"
uuid = "c0090381-4147-56d7-9ebc-da0b1113ec56"
version = "6.10.2+2"

[[deps.Qt6Declarative_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll", "Qt6ShaderTools_jll", "Qt6Svg_jll"]
git-tree-sha1 = "159d253ab126d5b29230cf53521899bea4ef4648"
registries = "General"
uuid = "629bc702-f1f5-5709-abd5-49b8460ea067"
version = "6.10.2+2"

[[deps.Qt6ShaderTools_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll"]
git-tree-sha1 = "4d85eedf69d875982c46643f6b4f66919d7e157b"
registries = "General"
uuid = "ce943373-25bb-56aa-8eca-768745ed7b5a"
version = "6.10.2+1"

[[deps.Qt6Svg_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll"]
git-tree-sha1 = "81587ff5ff25a4e1115ce191e36285ede0334c9d"
registries = "General"
uuid = "6de9746b-f93d-5813-b365-ba18ad4a9cf3"
version = "6.10.2+0"

[[deps.Qt6Wayland_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll", "Qt6Declarative_jll"]
git-tree-sha1 = "672c938b4b4e3e0169a07a5f227029d4905456f2"
registries = "General"
uuid = "e99dba38-086e-5de3-a5b1-6e4c66e897c3"
version = "6.10.2+1"

[[deps.REPL]]
deps = ["Base64", "Dates", "FileWatching", "InteractiveUtils", "JuliaSyntaxHighlighting", "Markdown", "Sockets", "StyledStrings", "Unicode"]
uuid = "3fa0cd96-eef1-5676-8a61-b3b8758bbffb"
version = "1.11.0"

[[deps.Random]]
deps = ["SHA"]
uuid = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
version = "1.11.0"

[[deps.RecipesBase]]
deps = ["PrecompileTools"]
git-tree-sha1 = "5c3d09cc4f31f5fc6af001c250bf1278733100ff"
registries = "General"
uuid = "3cdcf5f2-1ef4-517c-9805-6587b60abb01"
version = "1.3.4"

[[deps.RecipesPipeline]]
deps = ["Dates", "NaNMath", "PlotUtils", "PrecompileTools", "RecipesBase"]
git-tree-sha1 = "45cf9fd0ca5839d06ef333c8201714e888486342"
registries = "General"
uuid = "01d81517-befc-4cb6-b9ec-a95719d0359c"
version = "0.6.12"

[[deps.Reexport]]
git-tree-sha1 = "45e428421666073eab6f2da5c9d310d99bb12f9b"
registries = "General"
uuid = "189a3867-3050-52da-a836-e630ba90ab69"
version = "1.2.2"

[[deps.RelocatableFolders]]
deps = ["SHA", "Scratch"]
git-tree-sha1 = "ffdaf70d81cf6ff22c2b6e733c900c3321cab864"
registries = "General"
uuid = "05181044-ff0b-4ac5-8273-598c1e38db00"
version = "1.0.1"

[[deps.Requires]]
deps = ["UUIDs"]
git-tree-sha1 = "62389eeff14780bfe55195b7204c0d8738436d64"
registries = "General"
uuid = "ae029012-a4dd-5104-9daa-d747884805df"
version = "1.3.1"

[[deps.SHA]]
uuid = "ea8e919c-243c-51af-8825-aaa63cd721ce"
version = "1.0.0"

[[deps.Scratch]]
deps = ["Dates"]
git-tree-sha1 = "9b81b8393e50b7d4e6d0a9f14e192294d3b7c109"
registries = "General"
uuid = "6c6a2e73-6563-6170-7368-637461726353"
version = "1.3.0"

[[deps.Serialization]]
uuid = "9e88b42a-f829-5b0c-bbe9-9e923198166b"
version = "1.11.0"

[[deps.Showoff]]
deps = ["Dates"]
git-tree-sha1 = "8238217340ad0aaabe11afe39c1098b5bc9f4c8e"
registries = "General"
uuid = "992d4aef-0814-514b-bc4d-f2e9a6c4116f"
version = "1.1.1"

[[deps.Sockets]]
uuid = "6462fe0b-24de-5631-8697-dd941f90decc"
version = "1.11.0"

[[deps.SortingAlgorithms]]
deps = ["DataStructures"]
git-tree-sha1 = "13cd91cc9be159e3f4d95b857fa2aa383b53772a"
registries = "General"
uuid = "a2af1166-a08f-5f64-846c-94a0d3cef48c"
version = "1.2.3"

[[deps.SparseArrays]]
deps = ["Libdl", "LinearAlgebra", "Random", "Serialization", "SuiteSparse_jll"]
uuid = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
version = "1.13.0"

[[deps.Statistics]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "e2b53ce13a53367e96601081e33d34746b571bad"
registries = "General"
uuid = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"
version = "1.11.5"
weakdeps = ["SparseArrays"]

    [deps.Statistics.extensions]
    SparseArraysExt = ["SparseArrays"]

[[deps.StatsAPI]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "178ed29fd5b2a2cfc3bd31c13375ae925623ff36"
registries = "General"
uuid = "82ae8749-77ed-4fe6-ae5f-f523153014b0"
version = "1.8.0"

[[deps.StatsBase]]
deps = ["AliasTables", "DataAPI", "DataStructures", "IrrationalConstants", "LinearAlgebra", "LogExpFunctions", "Missings", "Printf", "Random", "SortingAlgorithms", "SparseArrays", "Statistics", "StatsAPI"]
git-tree-sha1 = "adb9da019510162e67a4493fc235c23203d8b09e"
registries = "General"
uuid = "2913bbd2-ae8a-5f71-8c99-4fb6c76f3a91"
version = "0.34.13"

[[deps.StructUtils]]
deps = ["Dates", "UUIDs"]
git-tree-sha1 = "b814d5005d6a529d740ffe06f8a86396f6501138"
registries = "General"
uuid = "ec057cc2-7a8d-4b58-b3b3-92acb9f63b42"
version = "2.9.2"

    [deps.StructUtils.extensions]
    StructUtilsLazilyInitializedFieldsExt = ["LazilyInitializedFields"]
    StructUtilsMeasurementsExt = ["Measurements"]
    StructUtilsStaticArraysCoreExt = ["StaticArraysCore"]
    StructUtilsTablesExt = ["Tables"]

    [deps.StructUtils.weakdeps]
    LazilyInitializedFields = "0e77f7df-68c5-4e49-93ce-4cd80f5598bf"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    StaticArraysCore = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
    Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"

[[deps.StyledStrings]]
uuid = "f489334b-da3d-4c2e-b8f0-e476e12c162b"
version = "1.11.0"

[[deps.SuiteSparse_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl", "libblastrampoline_jll"]
uuid = "bea87d4a-7f5b-5778-9afe-8cc45184846c"
version = "7.10.1+0"

[[deps.TOML]]
deps = ["Dates"]
uuid = "fa267f1f-6049-4f14-aa54-33bafae1ed76"
version = "1.0.3"

[[deps.Tar]]
deps = ["ArgTools", "SHA"]
uuid = "a4e569a6-e804-4fa4-b0f3-eef7a1d5b13e"
version = "1.10.0"

[[deps.TensorCore]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "1feb45f88d133a655e001435632f019a9a1bcdb6"
registries = "General"
uuid = "62fd8b95-f654-4bbd-a8a5-9c27f68ccd50"
version = "0.1.1"

[[deps.Test]]
deps = ["InteractiveUtils", "Logging", "Random", "Serialization"]
uuid = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
version = "1.11.0"

[[deps.Tricks]]
git-tree-sha1 = "311349fd1c93a31f783f977a71e8b062a57d4101"
registries = "General"
uuid = "410a4b4d-49e4-4fbc-ab6d-cb71b17b3775"
version = "0.1.13"

[[deps.URIs]]
git-tree-sha1 = "908fec9df6c5de98548ead82a468c95ccf6cd263"
registries = "General"
uuid = "5c2747f8-b7ea-4ff2-ba2e-563bfd36b1d4"
version = "1.7.0"

[[deps.UUIDs]]
deps = ["Random", "SHA"]
uuid = "cf7118a7-6976-5b1a-9a39-7adc72f591a4"
version = "1.11.0"

[[deps.Unicode]]
uuid = "4ec0a83e-493e-50e2-b9ac-8f72acf5a8f5"
version = "1.11.0"

[[deps.UnicodeFun]]
deps = ["REPL"]
git-tree-sha1 = "53915e50200959667e78a92a418594b428dffddf"
registries = "General"
uuid = "1cfade01-22cf-5700-b092-accc4b62d6e1"
version = "0.4.1"

[[deps.Unzip]]
git-tree-sha1 = "ca0969166a028236229f63514992fc073799bb78"
registries = "General"
uuid = "41fe7b60-77ed-43a1-b4f0-825fd5a5650d"
version = "0.2.0"

[[deps.Vulkan_Loader_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Wayland_jll", "Xorg_libX11_jll", "Xorg_libXrandr_jll", "xkbcommon_jll"]
git-tree-sha1 = "2f0486047a07670caad3a81a075d2e518acc5c59"
registries = "General"
uuid = "a44049a8-05dd-5a78-86c9-5fde0876e88c"
version = "1.3.243+0"

[[deps.Wayland_jll]]
deps = ["Artifacts", "EpollShim_jll", "Expat_jll", "JLLWrappers", "Libdl", "Libffi_jll"]
git-tree-sha1 = "96478df35bbc2f3e1e791bc7a3d0eeee559e60e9"
registries = "General"
uuid = "a2964d1f-97da-50d4-b82a-358c7fce9d89"
version = "1.24.0+0"

[[deps.XZ_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e52eca002a11c30a858185efdfb15311e1c7a6bf"
registries = "General"
uuid = "ffd25f8a-64ca-5728-b0f7-c24cf3aae800"
version = "5.8.4+0"

[[deps.Xorg_libICE_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "a3ea76ee3f4facd7a64684f9af25310825ee3668"
registries = "General"
uuid = "f67eecfb-183a-506d-b269-f58e52b52d7c"
version = "1.1.2+0"

[[deps.Xorg_libSM_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libICE_jll"]
git-tree-sha1 = "9c7ad99c629a44f81e7799eb05ec2746abb5d588"
registries = "General"
uuid = "c834827a-8449-5923-a945-d239c165b7dd"
version = "1.2.6+0"

[[deps.Xorg_libX11_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll", "Xorg_xtrans_jll"]
git-tree-sha1 = "808090ede1d41644447dd5cbafced4731c56bd2f"
registries = "General"
uuid = "4f6342f7-b3d2-589e-9d20-edeb45f2b2bc"
version = "1.8.13+0"

[[deps.Xorg_libXau_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "aa1261ebbac3ccc8d16558ae6799524c450ed16b"
registries = "General"
uuid = "0c0b7dd1-d40b-584c-a123-a41640f87eec"
version = "1.0.13+0"

[[deps.Xorg_libXcursor_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXfixes_jll", "Xorg_libXrender_jll"]
git-tree-sha1 = "6c74ca84bbabc18c4547014765d194ff0b4dc9da"
registries = "General"
uuid = "935fb764-8cf2-53bf-bb30-45bb1f8bf724"
version = "1.2.4+0"

[[deps.Xorg_libXdmcp_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "52858d64353db33a56e13c341d7bf44cd0d7b309"
registries = "General"
uuid = "a3789734-cfe1-5b06-b2d0-1dd0d9d62d05"
version = "1.1.6+0"

[[deps.Xorg_libXext_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "1a4a26870bf1e5d26cd585e38038d399d7e65706"
registries = "General"
uuid = "1082639a-0dae-5f34-9b06-72781eeb8cb3"
version = "1.3.8+0"

[[deps.Xorg_libXfixes_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "75e00946e43621e09d431d9b95818ee751e6b2ef"
registries = "General"
uuid = "d091e8ba-531a-589c-9de9-94069b037ed8"
version = "6.0.2+0"

[[deps.Xorg_libXi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll", "Xorg_libXfixes_jll"]
git-tree-sha1 = "dcb316b3ce0941f195537dda56bea4517fcd3ff5"
registries = "General"
uuid = "a51aa0fd-4e3c-5386-b890-e753decda492"
version = "1.8.4+0"

[[deps.Xorg_libXinerama_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll"]
git-tree-sha1 = "0ba01bc7396896a4ace8aab67db31403c71628f4"
registries = "General"
uuid = "d1454406-59df-5ea1-beac-c340f2130bc3"
version = "1.1.7+0"

[[deps.Xorg_libXrandr_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll", "Xorg_libXrender_jll"]
git-tree-sha1 = "6c174ef70c96c76f4c3f4d3cfbe09d018bcd1b53"
registries = "General"
uuid = "ec84b674-ba8e-5d96-8ba1-2a689ba10484"
version = "1.5.6+0"

[[deps.Xorg_libXrender_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "7ed9347888fac59a618302ee38216dd0379c480d"
registries = "General"
uuid = "ea2f1a96-1ddc-540d-b46f-429655e07cfa"
version = "0.9.12+0"

[[deps.Xorg_libpciaccess_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "58972370b81423fc546c56a60ed1a009450177c3"
registries = "General"
uuid = "a65dc6b1-eb27-53a1-bb3e-dea574b5389e"
version = "0.19.0+0"

[[deps.Xorg_libxcb_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXau_jll", "Xorg_libXdmcp_jll"]
git-tree-sha1 = "bfcaf7ec088eaba362093393fe11aa141fa15422"
registries = "General"
uuid = "c7cfdc94-dc32-55de-ac96-5a1b8d977c5b"
version = "1.17.1+0"

[[deps.Xorg_libxkbfile_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "ed756a03e95fff88d8f738ebc2849431bdd4fd1a"
registries = "General"
uuid = "cc61e674-0454-545c-8b26-ed2c68acab7a"
version = "1.2.0+0"

[[deps.Xorg_xcb_util_cursor_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_image_jll", "Xorg_xcb_util_jll", "Xorg_xcb_util_renderutil_jll"]
git-tree-sha1 = "9750dc53819eba4e9a20be42349a6d3b86c7cdf8"
registries = "General"
uuid = "e920d4aa-a673-5f3a-b3d7-f755a4d47c43"
version = "0.1.6+0"

[[deps.Xorg_xcb_util_image_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "f4fc02e384b74418679983a97385644b67e1263b"
registries = "General"
uuid = "12413925-8142-5f55-bb0e-6d7ca50bb09b"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll"]
git-tree-sha1 = "68da27247e7d8d8dafd1fcf0c3654ad6506f5f97"
registries = "General"
uuid = "2def613f-5ad1-5310-b15b-b15d46f528f5"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_keysyms_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "44ec54b0e2acd408b0fb361e1e9244c60c9c3dd4"
registries = "General"
uuid = "975044d2-76e6-5fbe-bf08-97ce7c6574c7"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_renderutil_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "5b0263b6d080716a02544c55fdff2c8d7f9a16a0"
registries = "General"
uuid = "0d47668e-0667-5a69-a72c-f761630bfb7e"
version = "0.3.10+0"

[[deps.Xorg_xcb_util_wm_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "f233c83cad1fa0e70b7771e0e21b061a116f2763"
registries = "General"
uuid = "c22f9ab0-d5fe-5066-847c-f4bb1cd4e361"
version = "0.4.2+0"

[[deps.Xorg_xkbcomp_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxkbfile_jll"]
git-tree-sha1 = "801a858fc9fb90c11ffddee1801bb06a738bda9b"
registries = "General"
uuid = "35661453-b289-5fab-8a00-3d9160c6a3a4"
version = "1.4.7+0"

[[deps.Xorg_xkeyboard_config_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xkbcomp_jll"]
git-tree-sha1 = "2e59214e017a55cb87474a00fa76035c82ac0e17"
registries = "General"
uuid = "33bec58e-1273-512f-9401-5d533626f822"
version = "2.47.0+2"

[[deps.Xorg_xtrans_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "a63799ff68005991f9d9491b6e95bd3478d783cb"
registries = "General"
uuid = "c5fb5394-a638-5e4d-96e5-b29de1b5cf10"
version = "1.6.0+0"

[[deps.Zlib_jll]]
deps = ["Libdl"]
uuid = "83775a58-1f1d-513f-b197-d71354ab007a"
version = "1.3.1+2"

[[deps.Zstd_jll]]
deps = ["CompilerSupportLibraries_jll", "Libdl"]
uuid = "3161d3a3-bdf6-5164-811a-617609db77b4"
version = "1.5.7+1"

[[deps.eudev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "c3b0e6196d50eab0c5ed34021aaa0bb463489510"
registries = "General"
uuid = "35ca27e7-8b34-5b7f-bca9-bdc33f59eb06"
version = "3.2.14+0"

[[deps.fzf_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b6a34e0e0960190ac2a4363a1bd003504772d631"
registries = "General"
uuid = "214eeab7-80f7-51ab-84ad-2988db7cef09"
version = "0.61.1+0"

[[deps.libaom_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1210ba774d3427387d307bf1f416d699b7c39417"
registries = "General"
uuid = "a4ae2306-e953-59d6-aa16-d00cac43593b"
version = "3.15.1+0"

[[deps.libass_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "HarfBuzz_jll", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "cb007192783c56d8249db4cf0e3495001edfe414"
registries = "General"
uuid = "0ac62f75-1d6f-5e53-bd7c-93b484bb37c0"
version = "0.17.5+0"

[[deps.libblastrampoline_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "8e850b90-86db-534c-a0d3-1478176c7d93"
version = "5.15.0+0"

[[deps.libdecor_jll]]
deps = ["Artifacts", "Dbus_jll", "JLLWrappers", "Libdl", "Libglvnd_jll", "Pango_jll", "Wayland_jll", "xkbcommon_jll"]
git-tree-sha1 = "9bf7903af251d2050b467f76bdbe57ce541f7f4f"
registries = "General"
uuid = "1183f4f0-6f2a-5f1a-908b-139f9cdfea6f"
version = "0.2.2+0"

[[deps.libdrm_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libpciaccess_jll"]
git-tree-sha1 = "28e57478e8a160d346a19c28b3fffb9273bcc9c2"
registries = "General"
uuid = "8e53e030-5e6c-5a89-a30b-be5b7263a166"
version = "2.4.134+0"

[[deps.libevdev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "56d643b57b188d30cccc25e331d416d3d358e557"
registries = "General"
uuid = "2db6ffa8-e38f-5e21-84af-90c45d0032cc"
version = "1.13.4+0"

[[deps.libfdk_aac_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "646634dd19587a56ee2f1199563ec056c5f228df"
registries = "General"
uuid = "f638f0a6-7fb0-5443-88ba-1cc74229b280"
version = "2.0.4+0"

[[deps.libinput_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "eudev_jll", "libevdev_jll", "mtdev_jll"]
git-tree-sha1 = "91d05d7f4a9f67205bd6cf395e488009fe85b499"
registries = "General"
uuid = "36db933b-70db-51c0-b978-0f229ee0e533"
version = "1.28.1+0"

[[deps.libpng_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "e51150d5ab85cee6fc36726850f0e627ad2e4aba"
registries = "General"
uuid = "b53b4c65-9356-5827-b1ea-8c7a1a84506f"
version = "1.6.58+0"

[[deps.libva_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll", "Xorg_libXext_jll", "Xorg_libXfixes_jll", "libdrm_jll"]
git-tree-sha1 = "7dbf96baae3310fe2fa0df0ccbb3c6288d5816c9"
registries = "General"
uuid = "9a156e7d-b971-5f62-b2c9-67348b8fb97c"
version = "2.23.0+0"

[[deps.libvorbis_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Ogg_jll"]
git-tree-sha1 = "11e1772e7f3cc987e9d3de991dd4f6b2602663a5"
registries = "General"
uuid = "f27f6e37-5d2b-51aa-960f-b287f2bc3b7a"
version = "1.3.8+0"

[[deps.mtdev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b4d631fd51f2e9cdd93724ae25b2efc198b059b1"
registries = "General"
uuid = "009596ad-96f7-51b1-9f1b-5ce2d5e8a71e"
version = "1.1.7+0"

[[deps.nghttp2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "8e850ede-7688-5339-a07c-302acd2aaf8d"
version = "1.67.1+0"

[[deps.p7zip_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "3f19e933-33d8-53b3-aaab-bd5110c3b7a0"
version = "17.8.2+0"

[[deps.x264_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "14cc7083fc6dff3cc44f2bc435ee96d06ed79aa7"
registries = "General"
uuid = "1270edf5-f2f9-52d2-97e9-ab00b5d0237a"
version = "10164.0.1+0"

[[deps.x265_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e7b67590c14d487e734dcb925924c5dc43ec85f3"
registries = "General"
uuid = "dfaa095f-4041-5dcd-9319-2fabd8486b76"
version = "4.1.0+0"

[[deps.xkbcommon_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll", "Xorg_xkeyboard_config_jll"]
git-tree-sha1 = "a1fc6507a40bf504527d0d4067d718f8e179b2b8"
registries = "General"
uuid = "d8fb68d0-12a3-5cfd-a85a-d49703b185fd"
version = "1.13.0+0"

[registries.General]
url = "https://github.com/JuliaRegistries/General.git"
uuid = "23338594-aafe-5451-b93e-139f81909106"
"""

# ╔═╡ Cell order:
# ╟─4473673b-bc71-45e8-91ef-237136c9dce4
# ╟─84d1c206-b303-41a2-bd98-bab364554f00
# ╟─2b2dcb90-08a6-4691-8430-d2ea98206538
# ╟─5de15a64-cdce-4c93-9ca7-96eb0c304bc7
# ╟─a5d8169d-d582-41d1-8e6a-508b9bfb7c35
# ╟─b8e38f3a-bd6f-450a-8b68-60759eae0911
# ╟─179902e3-5c42-4bf2-8f04-562abaae3c2a
# ╟─c04a949b-7929-459f-a1c6-0a2b15054082
# ╟─4292d5d2-e7d8-4225-b513-c98ea394d4d3
# ╟─25f802c5-946d-4291-af40-c4f9bb6e9b71
# ╟─a9bfaacb-b5a0-449f-8a0c-090b1f59b21c
# ╟─d9b54310-def5-4b12-8f7e-aacf068f4595
# ╟─0b0263c1-a481-4eb0-9bfb-ab2fb322ea64
# ╟─f63b1271-5bd6-4be0-a360-a44106c65b0c
# ╟─cec770e8-0018-4d38-b17d-e57e86e54398
# ╟─4e5768eb-97b5-47e6-91b1-b36960764c55
# ╟─ff2cc2e2-bf69-49ec-80c9-bb3daf06d53f
# ╟─4d64c73e-bcd2-46ab-a337-3e645c073e34
# ╟─c626485c-2153-416a-94a9-80cd8f23b0d3
# ╟─73cf67d9-93e2-49d7-9ee4-4aeb888dc618
# ╟─98584f3b-18c3-4c5c-bd19-c57dd7769862
# ╟─20914edd-2067-498e-9731-e82aa9131e11
# ╟─17729d5a-4a95-4b5f-b5df-6d6bad42dc13
# ╟─e82c6d16-4ba6-438c-960e-b6ca52ad79a1
# ╟─04c87bb0-7717-4c02-b4fb-b99f8f0de1c1
# ╟─afd504df-d8ba-4d52-b736-cadf017b2a6e
# ╟─a2bad076-aee1-409a-bae7-5dcd9a76fdce
# ╟─8ba955b0-3248-4a35-89ee-26417ce2bdfa
# ╟─7fc2a5f2-fa66-402f-bea7-0a6ff90fc330
# ╟─56b16a0e-fd18-4133-bca1-50e736355240
# ╟─a1d51917-33b8-4edd-9f4d-6effba0a4a1c
# ╟─df79f758-2923-472e-962f-57c1149ef16e
# ╟─479338b7-ae17-49c5-a96f-dd7ab1829dc8
# ╟─0bc7f4ab-9c00-4828-861d-81b373890030
# ╟─64f7f7ba-05ac-4511-9df5-00af4e6bc90c
# ╟─0fee4e9a-5fde-45b2-912a-dcddb128f599
# ╟─0ebf8974-339b-4e6e-aabe-be6aafbdb7c9
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
