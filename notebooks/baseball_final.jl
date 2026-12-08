### A Pluto.jl notebook ###
# v1.0.3

using Markdown
using InteractiveUtils

# ╔═╡ 001fcbb9-8781-4ff5-8e70-12114697290d
using Plots

# ╔═╡ 1a5999c1-ac31-4016-8f84-1fd3fc0510d2
using LinearAlgebra

# ╔═╡ d10102f1-8a48-4a8a-84f4-6bca441ef6e1
md"""
## Magnus Force
"""

# ╔═╡ 5d142b34-eda8-11f1-8559-bb2bc0f59ea6
begin
# ---------- geometry (ball radius = 1, ball at origin, y up) ----------
dir(φ) = [cosd(φ), sind(φ)]
hermite(p0, m0, p1, m1; n=300) =
	[(2t^3 - 3t^2 + 1) .* p0 .+ (t^3 - 2t^2 + t) .* m0 .+
	 (-2t^3 + 3t^2) .* p1 .+ (t^3 - t^2) .* m1  for t in range(0, 1; length=n)]
arc(r, θ1, θ2; n=200) = [r .* dir(θ) for θ in range(θ1, θ2; length=n)]

# illustrative stream passing OVER the ball; a = +1 surface moves with the air, -1 against it
function stream_over(a)
	blend(against, none, with) = a ≥ 0 ? none + a * (with - none) : none - a * (against - none)
	h0, r, θin = 0.45, blend(1.28, 1.20, 1.15), 150.0
	θout = blend(125.0, 90.0, 10.0)
	yend = blend(1.55, h0, -0.90)
	φend = blend(8.0, 0.0, -10.0)
	along(θ) = dir(θ - 90)
	A, A2, B = [-6.6, h0], [-2.6, h0], r .* dir(θin)
	C, D = r .* dir(θout), [6.6, yend]
	[hermite(A, A2 .- A, A2, A2 .- A; n=50);
	 hermite(A2, 1.6 .* dir(0), B, 0.8 .* along(θin))[2:end];
	 arc(r, θin, θout)[2:end];
	 hermite(C, 2.5 .* along(θout), D, 5.0 .* dir(φend))[2:end]]
end
stream_under(a) = [[x, -y] for (x, y) in stream_over(a)]

# illustrative speed: faster where surface helps the air, much slower where it opposes
function speed(p, a)
	near = a ≥ 0 ? 1.15 + 0.30a : 1.15 + 1.03a
	w = exp(-((hypot(p...) - 1) / 0.55)^2)
	1 + (near - 1) * w
end

# move a parcel of air along the path at the local speed; sample every dt seconds
function time_sample(path, a; U=1.5, dt=1/60)
	t = [0.0]
	for i in 2:length(path)
		ds = hypot((path[i] .- path[i-1])...)
		push!(t, t[end] + ds / (U * speed((path[i] .+ path[i-1]) ./ 2, a)))
	end
	pts = map(0:dt:t[end]) do τ
		i = clamp(searchsortedlast(t, τ), 1, length(t) - 1)
		f = (τ - t[i]) / (t[i+1] - t[i])
		(1 - f) .* path[i] .+ f .* path[i+1]
	end
	x, y = first.(pts), last.(pts)
	tx = [x[min(i+1, end)] - x[max(i-1, 1)] for i in eachindex(x)]
	ty = [y[min(i+1, end)] - y[max(i-1, 1)] for i in eachindex(y)]
	len = hypot.(tx, ty)
	r4(v) = round.(v; digits=4)
	(x=r4(x), y=r4(y), nx=r4(-ty ./ len), ny=r4(tx ./ len), T=t[end])
end

# Newton's 3rd law: downward turn of the air (3 radii behind ball) => upward push on ball
function heading(path, x0)
	i = findfirst(p -> p[1] ≥ x0, path)
	d = path[i] .- path[i-1]
	atan(d[2], d[1])
end
downwash(spin) = -(sin(heading(stream_over(spin), 3.0)) + sin(heading(stream_under(-spin), 3.0)))

airflow(spin) = (
	streams = [time_sample(stream_over(spin), spin), time_sample(stream_under(-spin), -spin)],
	omega   = 2.0 * spin,
	lift    = downwash(spin) / downwash(1.0),
)

flows = [airflow(s) for s in (-1.0, 0.0, 1.0)]   # topspin, no spin, backspin

# Julia data -> JavaScript text
js(x::Number) = string(x)
js(v::AbstractVector) = "[" * join(js.(v), ",") * "]"
js(t::NamedTuple) = "{" * join(["$k:" * js(v) for (k, v) in pairs(t)], ",") * "}"

HTML("<script>\nconst flows = " * js(flows) * "\n" * raw"""
const W = 960, H = 540, S = 80, cx = W / 2, cy = H / 2
const toX = x => cx + S * x, toY = y => cy - S * y
const HALF = 0.15, TRAIL = 6, TRAIL_DT = 0.035, PULSE = 0.9
const pulse = t => 0.45 + 0.55 * Math.max(0, Math.cos(2 * Math.PI * t / PULSE)) ** 3

const wrap = document.createElement("div")
const canvas = document.createElement("canvas")
canvas.width = 2 * W; canvas.height = 2 * H
canvas.style.cssText = "width:100%; display:block; border-radius:12px; background:#0a0d13"
const ctx = canvas.getContext("2d")

const puff = document.createElement("canvas")
puff.width = puff.height = 64
const pg = puff.getContext("2d"), grad = pg.createRadialGradient(32, 32, 0, 32, 32, 32)
grad.addColorStop(0, "rgba(255,255,255,1)")
grad.addColorStop(0.3, "rgba(255,255,255,0.55)")
grad.addColorStop(1, "rgba(255,255,255,0)")
pg.fillStyle = grad; pg.fillRect(0, 0, 64, 64)

const makeParticles = T => Array.from({length: 240}, () => {
  const s = Math.random()
  return { s, b: pulse(-s * T), side: (Math.random() + Math.random() + Math.random() - 1.5) / 1.5,
           size: 0.7 + 0.6 * Math.random() }
})
const st = { k: 2, show: false, clock: 0, angle: 0, shown: 0, lift: flows[2].lift,
             particles: flows[2].streams.map(p => makeParticles(p.T)) }

const bar = document.createElement("div")
bar.style.cssText = "display:flex; gap:8px; align-items:center; margin-top:10px; font-family:system-ui,sans-serif; font-size:15px"
const btns = ["↺ topspin", "no spin", "↻ backspin"].map((t, k) => {
  const b = document.createElement("button")
  b.textContent = t
  b.style.cssText = "padding:6px 14px; border-radius:8px; border:1px solid #888; cursor:pointer"
  b.onclick = () => { st.k = k; paint() }
  bar.appendChild(b); return b
})
const paint = () => btns.forEach((b, k) => {
  b.style.background = k === st.k ? "#d9ee3a" : "white"; b.style.fontWeight = k === st.k ? "700" : "400" })
paint()
const lab = document.createElement("label"), cb = document.createElement("input")
cb.type = "checkbox"; cb.onchange = () => { st.show = cb.checked }
lab.style.marginLeft = "16px"; lab.append(cb, " show forces"); bar.appendChild(lab)
wrap.append(canvas, bar)

function at(path, s, side) {
  const n = path.x.length, f = s * (n - 1), i = Math.floor(f), j = Math.min(i + 1, n - 1), w = f - i
  const L = a => a[i] + w * (a[j] - a[i])
  return [toX(L(path.x) + side * HALF * L(path.nx)), toY(L(path.y) + side * HALF * L(path.ny))]
}

function drawBall() {
  ctx.save(); ctx.translate(cx, cy)
  const body = ctx.createRadialGradient(-0.35 * S, -0.4 * S, 0.05 * S, 0, 0, S)
  body.addColorStop(0, "#f7ffa8"); body.addColorStop(0.6, "#d9ee3a"); body.addColorStop(1, "#97ac17")
  ctx.fillStyle = body
  ctx.beginPath(); ctx.arc(0, 0, S, 0, 2 * Math.PI); ctx.fill()
  ctx.clip(); ctx.rotate(st.angle)
  ctx.strokeStyle = "rgba(255,255,255,0.92)"; ctx.lineWidth = 6
  ctx.beginPath(); ctx.arc(-1.45 * S, 0, 1.05 * S, -1, 1); ctx.stroke()
  ctx.beginPath(); ctx.arc(1.45 * S, 0, 1.05 * S, Math.PI - 1, Math.PI + 1); ctx.stroke()
  ctx.restore()
}

function arrow(x0, y0, x1, y1, color, width) {
  const ang = Math.atan2(y1 - y0, x1 - x0), head = 4 * width
  ctx.strokeStyle = ctx.fillStyle = color; ctx.lineWidth = width; ctx.lineCap = "round"
  ctx.beginPath(); ctx.moveTo(x0, y0)
  ctx.lineTo(x1 - 0.8 * head * Math.cos(ang), y1 - 0.8 * head * Math.sin(ang)); ctx.stroke()
  ctx.beginPath(); ctx.moveTo(x1, y1)
  ctx.lineTo(x1 - head * Math.cos(ang - 0.45), y1 - head * Math.sin(ang - 0.45))
  ctx.lineTo(x1 - head * Math.cos(ang + 0.45), y1 - head * Math.sin(ang + 0.45))
  ctx.closePath(); ctx.fill()
}

function drawLabels(flow) {
  ctx.font = "17px system-ui, sans-serif"
  ctx.textAlign = "left"; ctx.fillStyle = "rgba(255,255,255,0.75)"
  ctx.fillText(flow.omega > 0.05 ? "backspin  ↻  clockwise" :
               flow.omega < -0.05 ? "topspin  ↺  counter-clockwise" : "no spin", 20, 34)
  ctx.fillText("air  →", toX(-5.7), toY(0.45) - 20)
  ctx.font = "13px system-ui, sans-serif"; ctx.fillStyle = "rgba(255,255,255,0.4)"
  ctx.fillText("ball's view: the ball flies ←, so the air flows →", 20, H - 18)
  ctx.textAlign = "right"
  ctx.fillText("illustrative airflow, not a CFD solution", W - 20, H - 18)
}

function drawForces() {
  ctx.globalAlpha = st.shown
  ctx.font = "600 18px system-ui, sans-serif"
  const L = st.lift
  if (Math.abs(L) < 0.04) {
    ctx.textAlign = "center"; ctx.fillStyle = "#ffffff"
    ctx.fillText("symmetric flow → no net push on the air → no Magnus force", cx, 70)
    return
  }
  const up = Math.sign(L)
  const tipY = cy - up * (1.05 + 1.15 * Math.abs(L)) * S
  arrow(cx, cy, cx, tipY, "#ff5c5c", 6)
  ctx.textAlign = "left"; ctx.fillStyle = "#ff8080"
  ctx.fillText("force on ball", cx + 16, tipY + (up > 0 ? 16 : -4))
  const ax = toX(3.3), y0 = toY(up * 0.9), y1 = y0 + up * 1.1 * Math.abs(L) * S
  arrow(ax, y0, ax, y1, "#5cc8ff", 5)
  ctx.fillStyle = "#8ad8ff"
  ctx.fillText(up > 0 ? "air pushed down" : "air pushed up", ax + 14, (y0 + y1) / 2 + 6)
}

let last = performance.now(), raf
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now
  const flow = flows[st.k]
  st.clock += dt
  st.angle += flow.omega * dt
  st.shown += ((st.show ? 1 : 0) - st.shown) * Math.min(1, 5 * dt)
  st.lift += (flow.lift - st.lift) * Math.min(1, 5 * dt)

  ctx.setTransform(2, 0, 0, 2, 0, 0)
  ctx.globalCompositeOperation = "source-over"; ctx.globalAlpha = 1
  ctx.fillStyle = "#0a0d13"; ctx.fillRect(0, 0, W, H)

  ctx.globalCompositeOperation = "lighter"
  flow.streams.forEach((path, k) => {
    for (const q of st.particles[k]) {
      q.s += dt / path.T
      if (q.s >= 1) { q.s -= 1; q.b = pulse(st.clock) }
      for (let n = 0; n < TRAIL; n++) {
        const s = q.s - n * TRAIL_DT / path.T
        if (s < 0) break
        const [X, Y] = at(path, s, q.side), r = 13 * q.size
        ctx.globalAlpha = 0.16 * q.b * (1 - n / TRAIL) * Math.min(1, s / 0.03, (1 - s) / 0.03)
        ctx.drawImage(puff, X - r, Y - r, 2 * r, 2 * r)
      }
    }
  })

  ctx.globalCompositeOperation = "source-over"; ctx.globalAlpha = 1
  drawBall()
  drawLabels(flow)
  if (st.shown > 0.01) drawForces()
  ctx.globalAlpha = 1
  raf = requestAnimationFrame(frame)
}
raf = requestAnimationFrame(frame)
invalidation.then(() => cancelAnimationFrame(raf))
return wrap
</script>
""")
end

# ╔═╡ 42771b21-103d-4041-859a-35bd021954bd
md"""
## Magnus force: momentum vs. pressure
*(cleaning up a question from last class)*

### What the air does: friction
The air right next to the ball gets dragged along by the spinning surface. With backspin, the top of the ball moves the same way as the air flowing past it, so the air there gets pulled along and follows the curve of the ball further around. On the bottom, the surface moves against the air, so the air slows down and breaks away from the ball earlier.

### The force in terms of momentum
Because the air hugs the top of the ball longer, it leaves the ball heading downward.
- The ball throws air down.
- By Newton's third law, the air pushes the ball up.

### The force in terms of pressure
**No spin:** air presses in on the ball from every side. Pressure is slightly higher lower down, so there's a small net push up. That's just the buoyancy force. Otherwise the top and bottom are symmetric, so there's no Magnus force.

**Backspin:**
- **Bottom:** the surface moves into the oncoming air and pushes against it, so the pressure is higher.
- **Top:** the surface moves with the air and pulls it along, so the pressure is lower.
- Higher pressure below than above gives a net push up.

### Same force, two descriptions
Momentum looks at the **air** (it gets thrown down). Pressure looks at the **ball's surface** (it gets pushed harder from below). Both describe the same upward force.
"""

# ╔═╡ edb89ca2-3ee6-4958-999c-c0d86a8e88aa
let
	W, H, R = 900, 430, 70
	r(x) = round(x, digits=1)

	# illustrative pressure around the ball (ψ = angle: 0° = back, 90° = top, 180° = front)
	# s = 0 for no spin, 1 for backspin
	pressure(ψ, s) = 1 + 0.35 * max(0, -cosd(ψ))^2 - 0.3 * sind(ψ)^2 - 0.15 * max(0, cosd(ψ)) - 0.5 * s * sind(ψ)

	# a streamline passing the ball at height o (o < 0 is above the ball)
	function flow(cx, cy, o, s)
		if s == 0          # symmetric: bends around the ball and comes back level
			"M $(cx-210) $(cy+o) C $(cx-90) $(cy+o), $(cx-90) $(cy+1.06*o), $cx $(cy+1.06*o) S $(cx+90) $(cy+o), $(cx+210) $(cy+o)"
		elseif o < 0       # over the top: follows the ball and leaves heading down
			"M $(cx-210) $(cy+o) C $(cx-90) $(cy+o), $(cx-90) $(cy+o), $cx $(cy+o) C $(cx+80) $(cy+o), $(cx+110) $(cy+o+25), $(cx+210) $(cy+o+75)"
		else               # underneath: slowed down and pushed away from the ball
			"M $(cx-210) $(cy+o) C $(cx-90) $(cy+o), $(cx-60) $(cy+o+10), $cx $(cy+o+14) C $(cx+80) $(cy+o+18), $(cx+120) $(cy+o+25), $(cx+210) $(cy+o+40)"
		end
	end

	marker(id, col) = "<marker id='$id' viewBox='0 0 10 10' refX='8' refY='5' markerWidth='4' markerHeight='4' orient='auto'><path d='M0,0 L10,5 L0,10 z' fill='$col'/></marker>"

	function panel(cx, cy, s, title, subtitle)
		parts = [
			"<text x='$(cx-205)' y='34' fill='#cfd6df' font-size='17'>$title</text>",
			"<text x='$(cx-205)' y='56' fill='#8b95a3' font-size='13'>$subtitle</text>",
		]
		for o in (-142, -112, 112, 142)
			push!(parts, "<path d='$(flow(cx, cy, o, s))' fill='none' stroke='#8fb8de' stroke-opacity='0.7' stroke-width='2' stroke-dasharray='8 9'><animate attributeName='stroke-dashoffset' from='0' to='-34' dur='0.9s' repeatCount='indefinite'/></path>")
		end
		for ψ in 0:15:345      # pressure arrows pushing in on the surface
			p = pressure(ψ, s)
			r1, r2 = R + 10 + 22p, R + 4
			c, col = p ≥ 1 ? ("hi", "#ff7b7b") : ("lo", "#5cc8ff")
			push!(parts, "<line x1='$(r(cx + r1*cosd(ψ)))' y1='$(r(cy - r1*sind(ψ)))' x2='$(r(cx + r2*cosd(ψ)))' y2='$(r(cy - r2*sind(ψ)))' stroke='$col' stroke-width='2.5' marker-end='url(#mag_$c)'/>")
		end
		push!(parts, "<circle cx='$cx' cy='$cy' r='$R' fill='#e8e6dc' stroke='#b9b6a8' stroke-width='2'/>")
		if s == 0
			push!(parts, "<text x='$cx' y='$(cy+5)' fill='#444' font-size='13' text-anchor='middle'>no up/down push</text>")
		else
			push!(parts,
				"<path d='M $(cx+36) $(cy+21) A 42 42 0 0 1 $(cx-36) $(cy+21)' fill='none' stroke='#777' stroke-width='2' marker-end='url(#mag_spin)'/>",
				"<line x1='$cx' y1='$(cy+8)' x2='$cx' y2='$(cy-52)' stroke='#1d9e75' stroke-width='5' marker-end='url(#mag_up)'/>",
				"<text x='$(cx+9)' y='$(cy-18)' fill='#1d6e56' font-size='12'>net push</text>")
		end
		push!(parts, "<text x='$(cx-205)' y='$(cy+5)' fill='#8fb8de' font-size='14'>air →</text>")
		join(parts)
	end

	HTML(string(
		"<svg viewBox='0 0 $W $H' style='width:100%;max-width:900px;background:#0f141b;border-radius:12px;font-family:system-ui,sans-serif'>",
		"<defs>", marker("mag_hi", "#ff7b7b"), marker("mag_lo", "#5cc8ff"), marker("mag_up", "#1d9e75"), marker("mag_spin", "#777"), "</defs>",
		panel(225, 215, 0, "No spin", "top and bottom match, so no up/down push"),
		"<line x1='450' y1='20' x2='450' y2='$(H-40)' stroke='#2a323d'/>",
		panel(675, 215, 1, "Backspin ↻ (top of ball moves with the air)", "top: lower pressure · bottom: higher, so a net push up"),
		"<text x='20' y='$(H-14)' fill='#8b95a3' font-size='12'>ball's view: the ball flies ←, so the air flows →</text>",
		"<text x='$(W-20)' y='$(H-14)' fill='#8b95a3' font-size='12' text-anchor='end'>arrow length = pressure on that patch (red higher, blue lower) · illustrative, not a simulation</text>",
		"</svg>"))
end

# ╔═╡ 8b5511d7-2556-4e02-a2ed-682e22baa57b
md"""
## New Spin Orientation: gyro
"""

# ╔═╡ d62b96a2-46b5-4256-b12a-c881ed74e0f7
html"""
<svg viewBox="0 0 450 400" width="100%" style="max-width:450px;font-family:Helvetica,Arial,sans-serif" xmlns="http://www.w3.org/2000/svg">
<rect width="450" height="400" rx="12" fill="#ffffff"/>
<defs><marker id="fb" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#2b6cb0"/></marker><marker id="fg" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#2f855a"/></marker><marker id="fo" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#dd6b20"/></marker><marker id="fk" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#444"/></marker></defs>
<text x="225" y="38" text-anchor="middle" font-size="19" font-weight="bold" fill="#222">Gyro spin: what the air does</text>
<text x="225" y="60" text-anchor="middle" font-size="13" fill="#666">looking down the flight path, ball coming at you</text>
<path id="ring84" d="M309.0,205.0 A84,84 0 1 0 141.0,205.0 A84,84 0 1 0 309.0,205.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.9"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.24s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.48s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.72s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.96s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.20s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.44s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.68s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.92s"><mpath href="#ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-2.16s"><mpath href="#ring84"/></animateMotion></circle>
<path id="ring104" d="M329.0,205.0 A104,104 0 1 0 121.0,205.0 A104,104 0 1 0 329.0,205.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.55"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.33s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.67s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.33s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.67s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.00s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.33s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.67s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.00s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.33s"><mpath href="#ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.67s"><mpath href="#ring104"/></animateMotion></circle>
<path id="ring124" d="M349.0,205.0 A124,124 0 1 0 101.0,205.0 A124,124 0 1 0 349.0,205.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.3"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.46s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.93s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-1.39s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-1.86s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-2.32s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-2.79s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-3.25s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-3.71s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-4.18s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-4.64s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-5.11s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-5.57s"><mpath href="#ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-6.04s"><mpath href="#ring124"/></animateMotion></circle>
<circle cx="225" cy="205" r="68" fill="#f7f3ea" stroke="#555" stroke-width="2"/>
<g><animateTransform attributeName="transform" type="rotate" from="0 225 205" to="-360 225 205" dur="2.4s" repeatCount="indefinite"/><path d="M181,153 Q225,205 181,257" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M269,153 Q225,205 269,257" fill="none" stroke="#c53030" stroke-width="2.2"/></g>
<line x1="238.0" y1="149.0" x2="212.0" y2="149.0" stroke="#2f855a" stroke-width="3" marker-end="url(#fg)"/>
<line x1="169.0" y1="192.0" x2="169.0" y2="218.0" stroke="#2f855a" stroke-width="3" marker-end="url(#fg)"/>
<line x1="212.0" y1="261.0" x2="238.0" y2="261.0" stroke="#2f855a" stroke-width="3" marker-end="url(#fg)"/>
<line x1="281.0" y1="218.0" x2="281.0" y2="192.0" stroke="#2f855a" stroke-width="3" marker-end="url(#fg)"/>
<circle cx="225" cy="205" r="9" fill="#fff" stroke="#444" stroke-width="1.8"/><circle cx="225" cy="205" r="2.8" fill="#444"/>
<text x="225" y="353" text-anchor="middle" font-size="13" fill="#2f855a">surface drags the air around in a swirl</text>
<text x="225" y="372" text-anchor="middle" font-size="13" fill="#333">same on every side: no side is favored</text>
<text x="297" y="291" font-size="11" fill="#444">⊙ axis points at you</text>
</svg>
"""

# ╔═╡ 6e0397b9-63bc-4cd4-b42d-6805c6013f62
md"""
### Gyro spin: why it doesn't move the ball

With gyro spin, the spin axis points along the flight path, like a football spiral. Seen from the front, the surface drags the air around the ball in a swirl.

The swirl is the same on every side of the ball, so no side ends up with lower pressure than another and the air isn't pushed in any particular direction. **No Magnus force.**

The air does drag back on the surface, against the spin. So the air slows the spin a little without moving the ball sideways.
"""

# ╔═╡ e9ffb0a7-fddd-43c1-984c-79946c4ce80f
md"""
### Sanity checking with the Magnus force equation

```math
\vec F_M = \tfrac12 \rho\, A\, v^2 \; C_L\!\left(\frac{r\,\omega\,\sin\alpha}{v}\right) \hat n,
\qquad \hat n = \frac{\vec\omega \times \vec v}{|\vec\omega \times \vec v|}
```

Spin orientation doesn't change ``\rho``, ``A``, ``v``, ``r`` or ``\omega``. It enters the size of the force through **one term**:

```math
\sin\alpha, \qquad \alpha = \text{angle between spin axis and flight path}
```

| Spin | ``\alpha`` | ``\sin\alpha`` | Magnus force |
|:--|:--:|:--:|:--|
| Backspin | 90° | 1 | full |
| Mixed | 30° | 0.5 | partial |
| Gyro | 0° | 0 | ``C_L(0) = 0 \Rightarrow \vec F_M = 0`` |
"""

# ╔═╡ 6738a0a1-c1d7-4bde-90a8-b24a982aa4e1
html"""
<svg viewBox="0 0 450 430" width="100%" style="max-width:450px;font-family:Helvetica,Arial,sans-serif" xmlns="http://www.w3.org/2000/svg">
<rect width="450" height="430" rx="12" fill="#ffffff"/>
<defs><marker id="ideal_g" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#2f855a"/></marker><marker id="ideal_k" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#444"/></marker><marker id="ideal_p" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#6b46c1"/></marker></defs>
<text x="225" y="38" text-anchor="middle" font-size="19" fill="#222" font-weight="bold">Ideal slider: pure sidespin (α = 90°)</text>
<text x="225" y="60" text-anchor="middle" font-size="13" fill="#666">catcher's view, right-handed pitcher</text>
<path d="M263.0,143.5 A81,81 0 0 1 263.0,286.5" fill="none" stroke="#3182ce" stroke-opacity="0.25" stroke-width="14" stroke-linecap="round"/>
<path id="ideal_fl0" d="M158.2,188.0 L81.9,137.0" stroke="#90cdf4" stroke-opacity="0.9" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ideal_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#ideal_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ideal_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="ideal_fl1" d="M154.3,201.3 L67.1,174.7" stroke="#90cdf4" stroke-opacity="0.9" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ideal_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#ideal_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ideal_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="ideal_fl2" d="M153.0,215.0 L62.0,215.0" stroke="#90cdf4" stroke-opacity="0.9" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ideal_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#ideal_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ideal_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="ideal_fl3" d="M154.3,228.7 L67.1,255.3" stroke="#90cdf4" stroke-opacity="0.9" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ideal_fl3"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#ideal_fl3"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ideal_fl3"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="ideal_fl4" d="M158.2,242.0 L81.9,293.0" stroke="#90cdf4" stroke-opacity="0.9" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#ideal_fl4"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#ideal_fl4"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#ideal_fl4"/></animateMotion><animate attributeName="opacity" values="0;0.9;0.9;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<circle cx="225" cy="215" r="68" fill="#f7f3ea" stroke="#555" stroke-width="2"/>
<defs><clipPath id="ideal_clip"><circle cx="225" cy="215" r="67"/></clipPath></defs>
<g clip-path="url(#ideal_clip)"><g><path d="M-91,153 Q-47,215 -91,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M-3,153 Q-47,215 -3,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M45,153 Q89,215 45,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M133,153 Q89,215 133,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M181,153 Q225,215 181,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M269,153 Q225,215 269,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M317,153 Q361,215 317,277" fill="none" stroke="#c53030" stroke-width="2.2"/><path d="M405,153 Q361,215 405,277" fill="none" stroke="#c53030" stroke-width="2.2"/><animateTransform attributeName="transform" type="translate" from="0 0" to="136 0" dur="2.4s" repeatCount="indefinite"/></g></g>
<line x1="203.0" y1="173.0" x2="247.0" y2="173.0" stroke="#2f855a" stroke-width="3" marker-end="url(#ideal_g)"/>
<line x1="203.0" y1="257.0" x2="247.0" y2="257.0" stroke="#2f855a" stroke-width="3" marker-end="url(#ideal_g)"/>
<line x1="225.0" y1="305.0" x2="225.0" y2="123.0" stroke="#444" stroke-width="1.6" stroke-dasharray="5,4" marker-end="url(#ideal_k)"/>
<text x="231" y="133" text-anchor="start" font-size="11" fill="#444">axis</text>
<line x1="225.0" y1="215.0" x2="363.0" y2="215.0" stroke="#6b46c1" stroke-width="5" marker-end="url(#ideal_p)"/>
<text x="333" y="237" text-anchor="middle" font-size="13" fill="#6b46c1" font-weight="bold" stroke="#ffffff" stroke-width="4" paint-order="stroke">Magnus</text>
<text x="333" y="153" text-anchor="middle" font-size="12" fill="#2b6cb0">air hugs</text>
<text x="333" y="168" text-anchor="middle" font-size="12" fill="#2b6cb0">this side</text>
<text x="117" y="123" text-anchor="middle" font-size="12" fill="#2b6cb0">air thrown</text>
<text x="117" y="138" text-anchor="middle" font-size="12" fill="#2b6cb0">off this side</text>
<text x="225" y="366" text-anchor="middle" font-size="13" fill="#2f855a">front of the ball sweeps toward the glove side</text>
<text x="225" y="386" text-anchor="middle" font-size="13" fill="#333">all the spin is active → full Magnus force</text>
</svg>
"""

# ╔═╡ e1cb842e-0589-43d4-a68a-3b9d03f39829
html"""
<svg viewBox="0 0 450 590" width="100%" style="max-width:450px;font-family:Helvetica,Arial,sans-serif" xmlns="http://www.w3.org/2000/svg">
<rect width="450" height="590" rx="12" fill="#ffffff"/>
<defs><marker id="real_g" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#2f855a"/></marker><marker id="real_k" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#444"/></marker><marker id="real_p" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#6b46c1"/></marker><marker id="real_b" markerUnits="userSpaceOnUse" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#2b6cb0"/></marker></defs>
<text x="225" y="38" text-anchor="middle" font-size="19" fill="#222" font-weight="bold">Real slider: partly gyro (α ≈ 30°)</text>
<text x="225" y="60" text-anchor="middle" font-size="13" fill="#666">catcher's view, right-handed pitcher</text>
<path id="real_ring84" d="M309.0,215.0 A84,84 0 1 0 141.0,215.0 A84,84 0 1 0 309.0,215.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.9"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.24s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.48s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.72s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-0.96s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.20s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.44s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.68s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-1.92s"><mpath href="#real_ring84"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.9"><animateMotion dur="2.4s" repeatCount="indefinite" begin="-2.16s"><mpath href="#real_ring84"/></animateMotion></circle>
<path id="real_ring104" d="M329.0,215.0 A104,104 0 1 0 121.0,215.0 A104,104 0 1 0 329.0,215.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.55"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.33s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-0.67s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.00s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.33s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-1.67s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.00s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.33s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-2.67s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.00s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.33s"><mpath href="#real_ring104"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.55"><animateMotion dur="4.0s" repeatCount="indefinite" begin="-3.67s"><mpath href="#real_ring104"/></animateMotion></circle>
<path id="real_ring124" d="M349.0,215.0 A124,124 0 1 0 101.0,215.0 A124,124 0 1 0 349.0,215.0" fill="none" stroke="#90cdf4" stroke-width="1.3" stroke-opacity="0.3"/>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.46s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-0.93s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-1.39s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-1.86s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-2.32s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-2.79s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-3.25s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-3.71s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-4.18s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-4.64s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-5.11s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-5.57s"><mpath href="#real_ring124"/></animateMotion></circle>
<circle r="2.8" fill="#2b6cb0" fill-opacity="0.3"><animateMotion dur="6.5s" repeatCount="indefinite" begin="-6.04s"><mpath href="#real_ring124"/></animateMotion></circle>
<path d="M288.8,165.1 A81,81 0 0 1 288.8,264.9" fill="none" stroke="#3182ce" stroke-opacity="0.18" stroke-width="14" stroke-linecap="round"/>
<path id="real_fl0" d="M155.5,196.4 L71.3,160.6" stroke="#90cdf4" stroke-opacity="0.6" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#real_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#real_fl0"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="real_fl1" d="M153.0,215.0 L62.0,215.0" stroke="#90cdf4" stroke-opacity="0.6" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#real_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#real_fl1"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<path id="real_fl2" d="M155.5,233.6 L71.3,269.4" stroke="#90cdf4" stroke-opacity="0.6" stroke-width="1.3"/>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.00s"><mpath href="#real_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.00s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-0.50s"><mpath href="#real_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-0.50s"/></circle>
<circle r="2.8" fill="#2b6cb0"><animateMotion dur="1.5s" repeatCount="indefinite" begin="-1.00s"><mpath href="#real_fl2"/></animateMotion><animate attributeName="opacity" values="0;0.6;0.6;0" keyTimes="0;0.1;0.7;1" dur="1.5s" repeatCount="indefinite" begin="-1.00s"/></circle>
<circle cx="225" cy="215" r="68" fill="#f7f3ea" stroke="#555" stroke-width="2"/>
<path d="M291.8,202.8 L291.6,202.2 L291.4,201.6 L291.1,200.9 L290.8,200.2 L290.4,199.5 L290.0,198.7 L289.5,197.9 L289.0,197.1 L288.4,196.2 L287.8,195.3 L287.2,194.3 L286.5,193.3 L285.8,192.3 L285.0,191.3 L284.2,190.2 L283.4,189.1 L282.5,188.0 L281.6,186.9 L280.6,185.7 L279.6,184.6 L278.6,183.4 L277.6,182.2 L276.5,181.0 L275.4,179.8 L274.2,178.6 L273.1,177.3 L271.9,176.1 L270.6,174.9 L269.4,173.7 L268.1,172.4 L266.8,171.2 L265.5,170.0 L264.1,168.8 L262.7,167.7 L261.3,166.5 L259.9,165.4 L258.5,164.3 L257.0,163.2 L255.5,162.1 L254.1,161.1 L252.5,160.0 L251.0,159.1 L249.5,158.1 L247.9,157.2 L246.4,156.3 L244.8,155.5 L243.2,154.7 L241.6,154.0 L240.0,153.3 L238.3,152.6 L236.7,152.0 L235.1,151.4 L233.4,150.9 L231.8,150.4 L230.1,150.0 L228.4,149.7 L226.8,149.4 L225.1,149.1 L223.4,148.9 L221.8,148.7 L220.1,148.7 L218.4,148.6 L216.7,148.6 L215.1,148.7 L213.4,148.8 L211.7,149.0 L210.1,149.2 L208.5,149.5 L206.8,149.9 L205.2,150.3 L203.6,150.7 L202.0,151.2 L200.4,151.8 L198.8,152.4 L197.2,153.0 L195.7,153.7 L194.1,154.4 M167.3,179.0 L166.5,180.4 L165.8,181.7 L165.1,183.1 L164.4,184.4 L163.8,185.7 L163.3,187.1 L162.8,188.4 L162.3,189.7 L161.9,191.0 L161.6,192.4 L161.3,193.7 L161.1,194.9 L160.9,196.2 L160.8,197.5 L160.8,198.7 L160.8,200.0 L160.8,201.2 L160.9,202.4 L161.1,203.6 L161.3,204.7 L161.6,205.9 L162.0,207.0 L162.4,208.1 L162.8,209.2 L163.4,210.2 L163.9,211.3 L164.6,212.3 L165.3,213.3 L166.0,214.3 L166.8,215.2 L167.7,216.2 L168.6,217.1 L169.5,218.0 L170.5,218.9 L171.6,219.8 L172.7,220.6 L173.9,221.4 L175.1,222.2 L176.3,223.0 L177.6,223.8 L178.9,224.6 L180.3,225.3 L181.7,226.1 L183.1,226.8 L184.6,227.5 L186.1,228.2 L187.7,228.9 L189.2,229.6 L190.8,230.3 L192.4,230.9 L194.1,231.6 L195.7,232.3 L197.4,232.9 L199.1,233.6 L200.8,234.3 L202.5,234.9 L204.2,235.6 L205.9,236.2 L207.6,236.9 L209.4,237.6 L211.1,238.3 L212.8,238.9 L214.5,239.6 L216.2,240.3 L217.8,241.0 L219.5,241.7 L221.1,242.5 L222.8,243.2 L224.4,243.9 L225.9,244.7 L227.5,245.4 L229.0,246.2 L230.4,247.0 L231.9,247.8 L233.3,248.6 L234.6,249.4 L236.0,250.2 L237.2,251.0 L238.5,251.9 L239.6,252.7 L240.8,253.6 L241.9,254.4 L242.9,255.3 L243.8,256.2 L244.8,257.1 L245.6,258.0 L246.4,258.9 L247.1,259.8 L247.8,260.7 L248.4,261.6 L249.0,262.5 L249.5,263.4 L249.9,264.2 L250.2,265.1 L250.5,266.0 L250.8,266.9 L250.9,267.8 L251.0,268.6 L251.0,269.5 L251.0,270.3 L250.9,271.1 L250.7,271.9 L250.5,272.7 L250.2,273.5 L249.9,274.2 L249.4,275.0 L249.0,275.7 L248.4,276.3 L247.8,277.0 L247.2,277.6 L246.5,278.2 L245.7,278.7 L244.9,279.2 L244.0,279.7 L243.1,280.2 L242.1,280.6 L241.1,280.9 L240.1,281.2" fill="none" stroke="#c53030" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><animate attributeName="d" values="M291.8,202.8 L291.6,202.2 L291.4,201.6 L291.1,200.9 L290.8,200.2 L290.4,199.5 L290.0,198.7 L289.5,197.9 L289.0,197.1 L288.4,196.2 L287.8,195.3 L287.2,194.3 L286.5,193.3 L285.8,192.3 L285.0,191.3 L284.2,190.2 L283.4,189.1 L282.5,188.0 L281.6,186.9 L280.6,185.7 L279.6,184.6 L278.6,183.4 L277.6,182.2 L276.5,181.0 L275.4,179.8 L274.2,178.6 L273.1,177.3 L271.9,176.1 L270.6,174.9 L269.4,173.7 L268.1,172.4 L266.8,171.2 L265.5,170.0 L264.1,168.8 L262.7,167.7 L261.3,166.5 L259.9,165.4 L258.5,164.3 L257.0,163.2 L255.5,162.1 L254.1,161.1 L252.5,160.0 L251.0,159.1 L249.5,158.1 L247.9,157.2 L246.4,156.3 L244.8,155.5 L243.2,154.7 L241.6,154.0 L240.0,153.3 L238.3,152.6 L236.7,152.0 L235.1,151.4 L233.4,150.9 L231.8,150.4 L230.1,150.0 L228.4,149.7 L226.8,149.4 L225.1,149.1 L223.4,148.9 L221.8,148.7 L220.1,148.7 L218.4,148.6 L216.7,148.6 L215.1,148.7 L213.4,148.8 L211.7,149.0 L210.1,149.2 L208.5,149.5 L206.8,149.9 L205.2,150.3 L203.6,150.7 L202.0,151.2 L200.4,151.8 L198.8,152.4 L197.2,153.0 L195.7,153.7 L194.1,154.4 M167.3,179.0 L166.5,180.4 L165.8,181.7 L165.1,183.1 L164.4,184.4 L163.8,185.7 L163.3,187.1 L162.8,188.4 L162.3,189.7 L161.9,191.0 L161.6,192.4 L161.3,193.7 L161.1,194.9 L160.9,196.2 L160.8,197.5 L160.8,198.7 L160.8,200.0 L160.8,201.2 L160.9,202.4 L161.1,203.6 L161.3,204.7 L161.6,205.9 L162.0,207.0 L162.4,208.1 L162.8,209.2 L163.4,210.2 L163.9,211.3 L164.6,212.3 L165.3,213.3 L166.0,214.3 L166.8,215.2 L167.7,216.2 L168.6,217.1 L169.5,218.0 L170.5,218.9 L171.6,219.8 L172.7,220.6 L173.9,221.4 L175.1,222.2 L176.3,223.0 L177.6,223.8 L178.9,224.6 L180.3,225.3 L181.7,226.1 L183.1,226.8 L184.6,227.5 L186.1,228.2 L187.7,228.9 L189.2,229.6 L190.8,230.3 L192.4,230.9 L194.1,231.6 L195.7,232.3 L197.4,232.9 L199.1,233.6 L200.8,234.3 L202.5,234.9 L204.2,235.6 L205.9,236.2 L207.6,236.9 L209.4,237.6 L211.1,238.3 L212.8,238.9 L214.5,239.6 L216.2,240.3 L217.8,241.0 L219.5,241.7 L221.1,242.5 L222.8,243.2 L224.4,243.9 L225.9,244.7 L227.5,245.4 L229.0,246.2 L230.4,247.0 L231.9,247.8 L233.3,248.6 L234.6,249.4 L236.0,250.2 L237.2,251.0 L238.5,251.9 L239.6,252.7 L240.8,253.6 L241.9,254.4 L242.9,255.3 L243.8,256.2 L244.8,257.1 L245.6,258.0 L246.4,258.9 L247.1,259.8 L247.8,260.7 L248.4,261.6 L249.0,262.5 L249.5,263.4 L249.9,264.2 L250.2,265.1 L250.5,266.0 L250.8,266.9 L250.9,267.8 L251.0,268.6 L251.0,269.5 L251.0,270.3 L250.9,271.1 L250.7,271.9 L250.5,272.7 L250.2,273.5 L249.9,274.2 L249.4,275.0 L249.0,275.7 L248.4,276.3 L247.8,277.0 L247.2,277.6 L246.5,278.2 L245.7,278.7 L244.9,279.2 L244.0,279.7 L243.1,280.2 L242.1,280.6 L241.1,280.9 L240.1,281.2;M289.7,194.2 L289.4,193.5 L289.1,192.9 L288.8,192.2 L288.3,191.4 L287.9,190.7 L287.4,189.9 L286.8,189.1 L286.2,188.2 L285.5,187.3 L284.8,186.4 L284.0,185.5 L283.2,184.6 L282.4,183.6 L281.5,182.6 L280.5,181.6 L279.6,180.6 L278.5,179.5 L277.5,178.5 L276.4,177.4 L275.2,176.4 L274.1,175.3 L272.9,174.2 L271.6,173.1 L270.3,172.0 L269.0,171.0 L267.7,169.9 L266.3,168.8 L264.9,167.7 L263.5,166.7 L262.1,165.6 L260.6,164.6 L259.1,163.6 L257.6,162.6 L256.0,161.6 L254.4,160.7 L252.9,159.8 L251.3,158.9 L249.6,158.0 L248.0,157.2 L246.3,156.4 L244.7,155.6 L243.0,154.9 L241.3,154.2 L239.6,153.6 L237.9,153.0 L236.2,152.4 L234.4,151.9 L232.7,151.4 L231.0,151.0 L229.2,150.6 L227.5,150.3 L225.7,150.0 L224.0,149.8 L222.2,149.6 L220.5,149.5 L218.7,149.4 L217.0,149.4 L215.3,149.5 L213.5,149.6 L211.8,149.7 L210.1,149.9 L208.4,150.2 L206.7,150.5 L205.0,150.9 L203.4,151.3 L201.7,151.8 L200.1,152.3 L198.5,152.9 L196.9,153.5 L195.3,154.2 L193.7,154.9 L192.2,155.7 L190.6,156.5 L189.1,157.4 L187.7,158.3 L186.2,159.3 L184.8,160.2 L183.4,161.3 L182.0,162.3 L180.7,163.4 L179.4,164.6 L178.1,165.8 L176.9,167.0 L175.7,168.2 L174.6,169.4 L173.4,170.7 L172.3,172.0 L171.3,173.3 L170.3,174.7 L169.3,176.0 L168.4,177.4 L167.5,178.8 L166.7,180.2 L165.9,181.6 L165.2,183.0 L164.5,184.4 L163.8,185.8 L163.2,187.2 L162.7,188.6 L162.2,190.0 L161.8,191.4 L161.4,192.8 L161.0,194.2 L160.7,195.6 L160.5,196.9 L160.3,198.3 L160.2,199.6 L160.2,201.0 L160.2,202.3 L160.2,203.5 L160.3,204.8 L160.5,206.0 L160.7,207.3 L161.0,208.5 L161.3,209.6 L161.7,210.8 L162.1,211.9 L162.6,213.0 L163.2,214.1 L163.8,215.1 L164.5,216.1 L165.2,217.1 L166.0,218.1 L166.8,219.0 L167.7,220.0 L168.6,220.8 L169.6,221.7 L170.7,222.5 L171.8,223.3 L172.9,224.1 L174.1,224.9 L175.3,225.6 L176.6,226.3 L177.9,227.0 L179.3,227.7 L180.7,228.3 L182.1,228.9 L183.6,229.5 L185.1,230.1 L186.7,230.7 L188.2,231.2 L189.9,231.8 L191.5,232.3 L193.2,232.8 L194.8,233.3 L196.5,233.8 L198.3,234.3 L200.0,234.8 L201.8,235.3 L203.5,235.7 L205.3,236.2 L207.1,236.6 L208.9,237.1 L210.7,237.6 L212.5,238.0 L214.3,238.5 L216.1,239.0 L217.9,239.5 L219.7,239.9 L221.4,240.4 L223.2,240.9 L224.9,241.4 L226.6,242.0 L228.3,242.5 L230.0,243.0 L231.6,243.6 L233.3,244.2 L234.8,244.7 L236.4,245.3 L237.9,245.9 L239.4,246.6 L240.8,247.2 L242.2,247.9 L243.6,248.5 L244.9,249.2 L246.1,249.9 L247.4,250.6 L248.5,251.3 L249.6,252.1 L250.7,252.8 L251.7,253.6 L252.6,254.4 L253.5,255.2 L254.3,256.0 L255.0,256.8 L255.7,257.6 L256.3,258.4 L256.9,259.3 L257.4,260.1 L257.8,261.0 L258.2,261.8 L258.5,262.7 L258.7,263.5 L258.9,264.4 L259.0,265.2 L259.0,266.1 L259.0,266.9 L258.9,267.7 L258.7,268.6 L258.5,269.4 L258.2,270.2 L257.8,271.0 L257.4,271.7 L256.9,272.5 L256.3,273.2 L255.7,273.9 L255.0,274.6 L254.3,275.3 L253.5,275.9 L252.6,276.5 L251.7,277.1 L250.8,277.7 L249.8,278.2 L248.7,278.7 L247.6,279.1;M286.0,185.1 L285.6,184.4 L285.2,183.7 L284.7,183.0 L284.1,182.2 L283.5,181.4 L282.8,180.6 L282.0,179.8 L281.3,179.0 L280.4,178.1 L279.5,177.3 L278.6,176.4 L277.6,175.5 L276.6,174.6 L275.5,173.6 L274.4,172.7 L273.3,171.8 L272.1,170.8 L270.8,169.9 L269.5,169.0 L268.2,168.0 L266.9,167.1 L265.5,166.2 L264.0,165.2 L262.6,164.3 L261.1,163.4 L259.6,162.5 L258.0,161.7 L256.4,160.8 L254.8,160.0 L253.2,159.2 L251.6,158.4 L249.9,157.6 L248.2,156.9 L246.5,156.2 L244.8,155.5 L243.1,154.8 L241.3,154.2 L239.5,153.7 L237.8,153.1 L236.0,152.7 L234.2,152.2 L232.4,151.8 L230.6,151.4 L228.8,151.1 L226.9,150.9 L225.1,150.6 L223.3,150.5 L221.5,150.3 L219.7,150.3 L217.9,150.3 L216.1,150.3 L214.3,150.4 L212.5,150.5 L210.7,150.7 L209.0,150.9 L207.2,151.2 L205.5,151.6 L203.7,152.0 L202.0,152.5 L200.3,153.0 L198.7,153.5 L197.0,154.1 L195.4,154.8 L193.8,155.5 L192.2,156.3 L190.6,157.1 L189.1,157.9 L187.6,158.8 L186.1,159.8 L184.6,160.8 L183.2,161.8 L181.8,162.9 L180.5,164.0 L179.2,165.1 L177.9,166.3 L176.6,167.5 L175.4,168.8 L174.2,170.1 L173.1,171.4 L172.0,172.7 L171.0,174.0 L169.9,175.4 L169.0,176.8 L168.1,178.2 L167.2,179.7 L166.3,181.1 L165.6,182.6 L164.8,184.0 L164.1,185.5 L163.5,187.0 L162.9,188.4 L162.3,189.9 L161.8,191.4 L161.4,192.9 L161.0,194.3 L160.7,195.8 L160.4,197.3 L160.2,198.7 L160.0,200.1 L159.9,201.5 L159.8,202.9 L159.8,204.3 L159.8,205.7 L159.9,207.0 L160.1,208.3 L160.3,209.6 L160.6,210.9 L160.9,212.1 L161.3,213.3 L161.7,214.5 L162.2,215.7 L162.7,216.8 L163.3,217.9 L164.0,218.9 L164.7,220.0 L165.5,221.0 L166.3,221.9 L167.1,222.9 L168.1,223.8 L169.0,224.6 L170.1,225.5 L171.1,226.3 L172.2,227.0 L173.4,227.8 L174.6,228.5 L175.9,229.1 L177.2,229.8 L178.5,230.4 L179.9,231.0 L181.3,231.5 L182.8,232.1 L184.3,232.6 L185.8,233.0 L187.4,233.5 L189.0,233.9 L190.6,234.3 L192.3,234.7 L194.0,235.1 L195.7,235.4 L197.4,235.8 L199.2,236.1 L201.0,236.4 L202.8,236.7 L204.6,237.0 L206.4,237.3 L208.2,237.5 L210.1,237.8 L211.9,238.0 L213.8,238.3 L215.6,238.6 L217.5,238.8 L219.3,239.1 L221.2,239.3 L223.0,239.6 L224.8,239.9 L226.6,240.2 L228.4,240.4 L230.2,240.7 L232.0,241.1 L233.7,241.4 L235.5,241.7 L237.2,242.1 L238.8,242.4 L240.5,242.8 L242.1,243.2 L243.6,243.6 L245.2,244.1 L246.7,244.5 L248.1,245.0 L249.5,245.5 L250.9,246.0 L252.2,246.5 L253.5,247.1 L254.7,247.7 L255.8,248.3 L256.9,248.9 L258.0,249.5 L259.0,250.2 L259.9,250.8 L260.8,251.5 L261.6,252.2 L262.4,253.0 L263.1,253.7 L263.7,254.5 L264.3,255.2 L264.8,256.0 L265.2,256.8 L265.6,257.6 L265.9,258.4 L266.1,259.3 L266.3,260.1 L266.4,260.9 L266.4,261.8 L266.4,262.6 L266.3,263.5 L266.1,264.3 L265.9,265.2 L265.5,266.0 L265.2,266.8 L264.7,267.6 L264.2,268.4 L263.7,269.2 L263.0,270.0 L262.3,270.8 L261.6,271.5 L260.8,272.3 L259.9,273.0 L259.0,273.7 L258.0,274.3 L257.0,275.0;M280.9,176.4 L280.4,175.7 L279.7,175.0 L279.1,174.3 L278.3,173.6 L277.5,172.8 L276.7,172.0 L275.8,171.3 L274.8,170.5 L273.8,169.7 L272.8,168.9 L271.7,168.1 L270.5,167.3 L269.3,166.5 L268.1,165.7 L266.8,164.9 L265.4,164.1 L264.1,163.4 L262.6,162.6 L261.2,161.8 L259.7,161.0 L258.2,160.3 L256.6,159.6 L255.0,158.9 L253.4,158.2 L251.8,157.5 L250.1,156.8 L248.4,156.2 L246.7,155.6 L244.9,155.1 L243.2,154.5 L241.4,154.0 L239.6,153.5 L237.8,153.1 L236.0,152.7 L234.1,152.3 L232.3,152.0 L230.4,151.7 L228.6,151.5 L226.7,151.3 L224.9,151.1 L223.0,151.0 L221.1,151.0 L219.3,151.0 L217.4,151.0 L215.6,151.1 L213.7,151.2 L211.9,151.4 L210.1,151.6 L208.3,151.9 L206.5,152.3 L204.7,152.7 L202.9,153.1 L201.2,153.6 L199.4,154.2 L197.7,154.8 L196.0,155.4 L194.4,156.1 L192.7,156.8 L191.1,157.6 L189.5,158.5 L188.0,159.4 L186.5,160.3 L185.0,161.3 L183.5,162.3 L182.1,163.4 L180.7,164.5 L179.3,165.7 L178.0,166.8 L176.7,168.1 L175.5,169.3 L174.3,170.6 L173.1,171.9 L172.0,173.3 L171.0,174.7 L169.9,176.1 L168.9,177.5 L168.0,178.9 L167.1,180.4 L166.3,181.9 L165.5,183.4 L164.7,184.9 L164.0,186.4 L163.4,187.9 L162.8,189.5 L162.2,191.0 L161.7,192.5 L161.3,194.1 L160.9,195.6 L160.6,197.1 L160.3,198.7 L160.1,200.2 L159.9,201.7 L159.8,203.2 L159.7,204.6 L159.7,206.1 L159.7,207.5 L159.8,208.9 L160.0,210.3 L160.2,211.7 L160.5,213.0 L160.8,214.3 L161.1,215.6 L161.6,216.9 L162.1,218.1 L162.6,219.3 L163.2,220.5 L163.8,221.6 L164.5,222.7 L165.3,223.7 L166.1,224.7 L166.9,225.7 L167.8,226.6 L168.8,227.5 L169.8,228.4 L170.8,229.2 L171.9,230.0 L173.0,230.8 L174.2,231.5 L175.5,232.1 L176.7,232.8 L178.1,233.4 L179.4,233.9 L180.8,234.4 L182.3,234.9 L183.7,235.4 L185.2,235.8 L186.8,236.2 L188.4,236.5 L190.0,236.9 L191.6,237.2 L193.3,237.4 L195.0,237.7 L196.7,237.9 L198.5,238.1 L200.2,238.3 L202.0,238.4 L203.8,238.5 L205.7,238.7 L207.5,238.8 L209.3,238.8 L211.2,238.9 L213.1,239.0 L215.0,239.0 L216.8,239.1 L218.7,239.1 L220.6,239.2 L222.5,239.2 L224.4,239.3 L226.2,239.3 L228.1,239.4 L229.9,239.4 L231.8,239.5 L233.6,239.6 L235.4,239.7 L237.2,239.8 L239.0,239.9 L240.7,240.0 L242.4,240.1 L244.1,240.3 L245.8,240.5 L247.4,240.7 L249.0,240.9 L250.5,241.1 L252.1,241.4 L253.5,241.7 L255.0,242.0 L256.4,242.3 L257.7,242.7 L259.0,243.1 L260.3,243.5 L261.5,243.9 L262.6,244.4 L263.7,244.9 L264.8,245.4 L265.8,245.9 L266.7,246.5 L267.6,247.1 L268.4,247.7 L269.1,248.3 L269.8,249.0 L270.4,249.7 L271.0,250.4 L271.5,251.1 L271.9,251.9 L272.3,252.6 L272.6,253.4 L272.8,254.2 L273.0,255.0 L273.1,255.9 L273.1,256.7 L273.1,257.6 L273.0,258.4 L272.8,259.3 L272.5,260.1 L272.2,261.0 L271.9,261.9 L271.4,262.7 L270.9,263.6 L270.4,264.5 L269.7,265.3 L269.0,266.2 L268.3,267.0 L267.5,267.8 L266.6,268.6 L265.7,269.4 L264.7,270.2;M275.1,169.1 L274.4,168.4 L273.7,167.8 L272.9,167.1 L272.1,166.4 L271.2,165.8 L270.2,165.1 L269.2,164.4 L268.1,163.8 L267.0,163.1 L265.8,162.4 L264.6,161.8 L263.3,161.1 L262.0,160.5 L260.6,159.8 L259.2,159.2 L257.8,158.6 L256.3,158.0 L254.8,157.4 L253.2,156.8 L251.6,156.3 L250.0,155.7 L248.3,155.2 L246.6,154.7 L244.9,154.3 L243.2,153.9 L241.4,153.5 L239.6,153.1 L237.8,152.8 L236.0,152.5 L234.2,152.2 L232.3,152.0 L230.5,151.8 L228.6,151.6 L226.7,151.5 L224.8,151.4 L222.9,151.4 L221.1,151.4 L219.2,151.5 L217.3,151.6 L215.4,151.7 L213.5,151.9 L211.7,152.2 L209.8,152.5 L208.0,152.8 L206.1,153.2 L204.3,153.7 L202.5,154.2 L200.7,154.7 L199.0,155.3 L197.2,155.9 L195.5,156.6 L193.8,157.4 L192.2,158.2 L190.5,159.0 L188.9,159.9 L187.4,160.8 L185.8,161.8 L184.3,162.8 L182.8,163.9 L181.4,165.0 L180.0,166.1 L178.7,167.3 L177.3,168.5 L176.1,169.8 L174.8,171.1 L173.6,172.4 L172.5,173.8 L171.4,175.2 L170.3,176.6 L169.3,178.0 L168.3,179.5 L167.4,181.0 L166.6,182.5 L165.8,184.0 L165.0,185.6 L164.3,187.1 L163.6,188.7 L163.0,190.3 L162.4,191.9 L161.9,193.4 L161.5,195.0 L161.1,196.6 L160.8,198.2 L160.5,199.8 L160.2,201.4 L160.1,202.9 L159.9,204.5 L159.9,206.0 L159.8,207.6 L159.9,209.1 L160.0,210.6 L160.1,212.0 L160.3,213.5 L160.6,214.9 L160.9,216.3 L161.3,217.6 L161.7,219.0 L162.2,220.3 L162.7,221.5 L163.3,222.8 L163.9,223.9 L164.6,225.1 L165.4,226.2 L166.1,227.3 L167.0,228.3 L167.9,229.3 L168.8,230.3 L169.8,231.2 L170.8,232.1 L171.9,232.9 L173.0,233.7 L174.2,234.4 L175.4,235.1 L176.6,235.8 L177.9,236.4 L179.3,236.9 L180.7,237.5 L182.1,237.9 L183.5,238.4 L185.0,238.8 L186.5,239.1 L188.1,239.4 L189.7,239.7 L191.3,240.0 L192.9,240.2 L194.6,240.3 L196.3,240.5 L198.0,240.6 L199.7,240.7 L201.5,240.7 L203.3,240.7 L205.1,240.7 L206.9,240.7 L208.8,240.6 L210.6,240.6 L212.5,240.5 L214.3,240.4 L216.2,240.2 L218.1,240.1 L220.0,240.0 L221.9,239.8 L223.7,239.6 L225.6,239.5 L227.5,239.3 L229.4,239.1 L231.2,239.0 L233.1,238.8 L235.0,238.6 L236.8,238.5 L238.6,238.3 L240.4,238.2 L242.2,238.1 L243.9,238.0 L245.7,237.9 L247.4,237.8 L249.1,237.8 L250.7,237.7 L252.4,237.7 L253.9,237.7 L255.5,237.8 L257.0,237.9 L258.5,237.9 L259.9,238.1 L261.4,238.2 L262.7,238.4 L264.0,238.6 L265.3,238.8 L266.5,239.1 L267.7,239.4 L268.8,239.8 L269.9,240.1 L270.9,240.5 L271.8,240.9 L272.7,241.4 L273.6,241.9 L274.4,242.4 L275.1,243.0 L275.8,243.6 L276.4,244.2 L276.9,244.8 L277.4,245.5 L277.8,246.2 L278.2,246.9 L278.5,247.7 L278.7,248.5 L278.8,249.3 L278.9,250.1 L279.0,250.9 L278.9,251.8 L278.8,252.6 L278.7,253.5 L278.4,254.4 L278.1,255.3 L277.8,256.2 L277.3,257.1 L276.8,258.1 L276.3,259.0 L275.7,259.9 L275.0,260.8 L274.2,261.8 L273.4,262.7;M268.2,162.5 L267.5,162.0 L266.6,161.4 L265.7,160.8 L264.8,160.3 L263.8,159.7 L262.7,159.2 L261.6,158.6 L260.4,158.1 L259.2,157.6 L257.9,157.1 L256.6,156.6 L255.3,156.1 L253.8,155.6 L252.4,155.2 L250.9,154.7 L249.3,154.3 L247.8,153.9 L246.2,153.6 L244.5,153.2 L242.8,152.9 L241.1,152.6 L239.4,152.3 L237.7,152.1 L235.9,151.9 L234.1,151.7 L232.3,151.6 L230.4,151.5 L228.6,151.5 L226.7,151.4 L224.9,151.5 L223.0,151.5 L221.1,151.6 L219.2,151.8 L217.3,151.9 L215.5,152.2 L213.6,152.5 L211.7,152.8 L209.8,153.1 L208.0,153.6 L206.1,154.0 L204.3,154.5 L202.5,155.1 L200.7,155.7 L198.9,156.3 L197.2,157.0 L195.4,157.8 L193.7,158.6 L192.1,159.4 L190.4,160.3 L188.8,161.2 L187.2,162.2 L185.6,163.2 L184.1,164.3 L182.6,165.4 L181.2,166.5 L179.8,167.7 L178.4,168.9 L177.1,170.2 L175.8,171.5 L174.6,172.8 L173.4,174.2 L172.3,175.6 L171.2,177.0 L170.1,178.5 L169.1,179.9 L168.2,181.4 L167.3,183.0 L166.4,184.5 L165.6,186.1 L164.9,187.7 L164.2,189.3 L163.6,190.9 L163.0,192.5 L162.5,194.1 L162.0,195.8 L161.6,197.4 L161.2,199.0 L160.9,200.7 L160.7,202.3 L160.5,203.9 L160.4,205.5 L160.3,207.1 L160.3,208.7 L160.3,210.3 L160.4,211.8 L160.5,213.4 L160.7,214.9 L161.0,216.4 L161.3,217.9 L161.7,219.3 L162.1,220.7 L162.6,222.1 L163.1,223.4 L163.7,224.7 L164.3,226.0 L165.0,227.2 L165.7,228.4 L166.5,229.6 L167.3,230.7 L168.2,231.8 L169.1,232.8 L170.1,233.8 L171.1,234.7 L172.2,235.6 L173.3,236.4 L174.5,237.2 L175.6,238.0 L176.9,238.6 L178.2,239.3 L179.5,239.9 L180.8,240.4 L182.2,240.9 L183.6,241.4 L185.1,241.8 L186.6,242.2 L188.1,242.5 L189.7,242.7 L191.3,243.0 L192.9,243.1 L194.5,243.3 L196.2,243.4 L197.9,243.4 L199.6,243.4 L201.3,243.4 L203.1,243.4 L204.8,243.3 L206.6,243.1 L208.4,243.0 L210.2,242.8 L212.1,242.6 L213.9,242.3 L215.8,242.1 L217.6,241.8 L219.5,241.5 L221.3,241.2 L223.2,240.8 L225.1,240.5 L226.9,240.1 L228.8,239.8 L230.7,239.4 L232.5,239.0 L234.4,238.6 L236.2,238.2 L238.0,237.9 L239.8,237.5 L241.6,237.1 L243.4,236.8 L245.2,236.4 L246.9,236.1 L248.7,235.8 L250.4,235.5 L252.0,235.2 L253.7,234.9 L255.3,234.7 L256.9,234.5 L258.5,234.3 L260.0,234.1 L261.5,234.0 L263.0,233.9 L264.4,233.8 L265.8,233.8 L267.1,233.8 L268.4,233.8 L269.6,233.9 L270.9,234.0 L272.0,234.1 L273.1,234.3 L274.2,234.5 L275.2,234.7 L276.2,235.0 L277.1,235.3 L278.0,235.7 L278.8,236.1 L279.5,236.5 L280.2,237.0 L280.9,237.5 L281.4,238.1 L281.9,238.7 L282.4,239.3 L282.8,239.9 L283.1,240.6 L283.4,241.3 L283.6,242.1 L283.8,242.9 L283.9,243.7 L283.9,244.5 L283.9,245.4 L283.8,246.2 L283.6,247.1 L283.4,248.1 L283.1,249.0 L282.7,250.0 L282.3,250.9 L281.8,251.9 L281.3,252.9 L280.7,253.9 L280.1,254.9;M260.5,157.0 L259.6,156.6 L258.7,156.1 L257.7,155.7 L256.7,155.2 L255.6,154.8 L254.4,154.4 L253.2,154.0 L252.0,153.7 L250.7,153.3 L249.3,153.0 L247.9,152.7 L246.5,152.4 L245.0,152.1 L243.5,151.9 L241.9,151.7 L240.3,151.5 L238.7,151.3 L237.1,151.2 L235.4,151.1 L233.7,151.0 L231.9,151.0 L230.2,151.0 L228.4,151.0 L226.6,151.1 L224.8,151.2 L222.9,151.4 L221.1,151.6 L219.3,151.8 L217.4,152.1 L215.6,152.4 L213.7,152.7 L211.9,153.1 L210.0,153.6 L208.2,154.1 L206.4,154.6 L204.5,155.2 L202.7,155.8 L200.9,156.4 L199.2,157.2 L197.4,157.9 L195.7,158.7 L194.0,159.6 L192.3,160.5 L190.6,161.4 L189.0,162.4 L187.4,163.4 L185.9,164.5 L184.3,165.6 L182.9,166.7 L181.4,167.9 L180.0,169.1 L178.6,170.4 L177.3,171.7 L176.0,173.0 L174.8,174.4 L173.6,175.8 L172.5,177.2 L171.4,178.7 L170.3,180.2 L169.4,181.7 L168.4,183.3 L167.5,184.8 L166.7,186.4 L165.9,188.0 L165.2,189.6 L164.5,191.3 L163.9,192.9 L163.4,194.6 L162.9,196.2 L162.4,197.9 L162.1,199.6 L161.7,201.3 L161.5,202.9 L161.3,204.6 L161.1,206.3 L161.0,207.9 L161.0,209.6 L161.0,211.2 L161.1,212.8 L161.2,214.4 L161.4,216.0 L161.6,217.6 L161.9,219.1 L162.3,220.6 L162.7,222.1 L163.2,223.5 L163.7,225.0 L164.3,226.3 L164.9,227.7 L165.6,229.0 L166.3,230.3 L167.1,231.5 L167.9,232.7 L168.8,233.8 L169.7,234.9 L170.7,236.0 L171.7,237.0 L172.8,237.9 L173.9,238.9 L175.0,239.7 L176.2,240.5 L177.4,241.3 L178.7,242.0 L180.0,242.6 L181.3,243.2 L182.7,243.8 L184.1,244.3 L185.5,244.7 L187.0,245.1 L188.5,245.4 L190.1,245.7 L191.6,246.0 L193.2,246.1 L194.8,246.3 L196.4,246.4 L198.1,246.4 L199.8,246.4 L201.5,246.3 L203.2,246.2 L204.9,246.1 L206.7,245.9 L208.5,245.7 L210.2,245.4 L212.0,245.1 L213.8,244.8 L215.6,244.5 L217.4,244.1 L219.3,243.6 L221.1,243.2 L222.9,242.7 L224.8,242.2 L226.6,241.7 L228.4,241.2 L230.2,240.6 L232.1,240.1 L233.9,239.5 L235.7,238.9 L237.5,238.4 L239.3,237.8 L241.1,237.2 L242.8,236.6 L244.6,236.0 L246.3,235.4 L248.1,234.9 L249.8,234.3 L251.4,233.8 L253.1,233.2 L254.7,232.7 L256.4,232.2 L257.9,231.8 L259.5,231.3 L261.0,230.9 L262.5,230.5 L264.0,230.2 L265.5,229.8 L266.9,229.5 L268.2,229.3 L269.6,229.0 L270.9,228.9 L272.1,228.7 L273.3,228.6 L274.5,228.5 L275.6,228.5 L276.7,228.5 L277.8,228.5 L278.8,228.6 L279.7,228.8 L280.6,228.9 L281.5,229.2 L282.3,229.4 L283.0,229.8 L283.7,230.1 L284.4,230.5 L285.0,231.0 L285.5,231.4 L286.0,232.0 L286.4,232.5 L286.8,233.1 L287.1,233.8 L287.4,234.5 L287.6,235.2 L287.7,236.0 L287.8,236.8 L287.8,237.6 L287.8,238.5 L287.7,239.3 L287.6,240.3 L287.3,241.2 L287.1,242.2 L286.7,243.2 L286.3,244.2 L285.9,245.2;M252.1,152.7 L251.1,152.3 L250.1,152.0 L249.1,151.7 L248.0,151.4 L246.8,151.2 L245.6,151.0 L244.3,150.8 L243.0,150.6 L241.7,150.4 L240.3,150.3 L238.8,150.2 L237.3,150.1 L235.8,150.1 L234.3,150.1 L232.7,150.1 L231.1,150.2 L229.4,150.3 L227.7,150.4 L226.1,150.5 L224.3,150.7 L222.6,151.0 L220.9,151.3 L219.1,151.6 L217.3,151.9 L215.5,152.3 L213.8,152.8 L212.0,153.2 L210.2,153.8 L208.4,154.3 L206.6,154.9 L204.8,155.6 L203.1,156.3 L201.3,157.0 L199.6,157.8 L197.9,158.6 L196.1,159.5 L194.5,160.4 L192.8,161.3 L191.2,162.3 L189.6,163.3 L188.0,164.4 L186.4,165.5 L184.9,166.7 L183.4,167.9 L182.0,169.1 L180.6,170.4 L179.2,171.7 L177.9,173.0 L176.7,174.4 L175.4,175.8 L174.2,177.3 L173.1,178.8 L172.0,180.3 L171.0,181.8 L170.0,183.3 L169.1,184.9 L168.2,186.5 L167.4,188.1 L166.6,189.8 L165.9,191.4 L165.3,193.1 L164.7,194.8 L164.2,196.5 L163.7,198.2 L163.3,199.9 L162.9,201.6 L162.6,203.3 L162.4,205.0 L162.2,206.7 L162.1,208.4 L162.0,210.1 L162.0,211.8 L162.1,213.5 L162.2,215.1 L162.4,216.8 L162.6,218.4 L162.9,220.0 L163.2,221.6 L163.6,223.1 L164.1,224.6 L164.6,226.1 L165.2,227.6 L165.8,229.0 L166.4,230.4 L167.2,231.7 L167.9,233.0 L168.8,234.3 L169.6,235.5 L170.6,236.7 L171.5,237.8 L172.5,238.9 L173.6,239.9 L174.7,240.9 L175.8,241.9 L177.0,242.7 L178.2,243.6 L179.5,244.3 L180.8,245.1 L182.1,245.7 L183.5,246.3 L184.9,246.9 L186.3,247.4 L187.7,247.8 L189.2,248.2 L190.8,248.5 L192.3,248.8 L193.9,249.0 L195.5,249.2 L197.1,249.3 L198.7,249.3 L200.3,249.3 L202.0,249.3 L203.7,249.2 L205.4,249.0 L207.1,248.8 L208.9,248.6 L210.6,248.3 L212.3,248.0 L214.1,247.6 L215.9,247.2 L217.7,246.7 L219.4,246.2 L221.2,245.7 L223.0,245.1 L224.8,244.5 L226.6,243.9 L228.3,243.2 L230.1,242.5 L231.9,241.8 L233.7,241.1 L235.4,240.4 L237.2,239.6 L238.9,238.9 L240.7,238.1 L242.4,237.3 L244.1,236.6 L245.8,235.8 L247.5,235.0 L249.2,234.2 L250.8,233.4 L252.5,232.7 L254.1,231.9 L255.7,231.2 L257.2,230.4 L258.8,229.7 L260.3,229.0 L261.8,228.4 L263.3,227.7 L264.7,227.1 L266.2,226.5 L267.5,226.0 L268.9,225.5 L270.2,225.0 L271.5,224.5 L272.8,224.1 L274.0,223.7 L275.2,223.4 L276.3,223.1 L277.5,222.9 L278.5,222.7 L279.6,222.5 L280.6,222.4 L281.5,222.3 L282.4,222.3 L283.3,222.3 L284.1,222.4 L284.9,222.6 L285.6,222.7 L286.3,223.0 L286.9,223.3 L287.5,223.6 L288.1,224.0 L288.6,224.4 L289.0,224.9 L289.4,225.4 L289.8,226.0 L290.0,226.6 L290.3,227.2 L290.5,227.9 L290.6,228.7 L290.7,229.5 L290.7,230.3 L290.7,231.2 L290.6,232.1 L290.4,233.0 L290.2,234.0 L290.0,235.0;M244.0,149.8 L243.1,149.6 L242.1,149.4 L241.1,149.2 L240.0,149.1 L238.8,149.0 L237.6,148.9 L236.4,148.9 L235.1,148.9 L233.7,148.9 L232.4,149.0 L231.0,149.1 L229.5,149.2 L228.0,149.4 L226.5,149.6 L225.0,149.8 L223.4,150.1 L221.8,150.4 L220.2,150.8 L218.5,151.2 L216.9,151.6 L215.2,152.0 L213.5,152.6 L211.8,153.1 L210.1,153.7 L208.4,154.3 L206.7,155.0 L205.1,155.7 L203.4,156.5 L201.7,157.3 L200.0,158.1 L198.3,159.0 L196.7,159.9 L195.1,160.9 L193.4,161.9 L191.8,163.0 L190.3,164.1 L188.7,165.2 L187.2,166.4 L185.7,167.6 L184.3,168.8 L182.9,170.1 L181.5,171.4 L180.2,172.8 L178.9,174.2 L177.6,175.6 L176.4,177.1 L175.2,178.5 L174.1,180.1 L173.1,181.6 L172.0,183.2 L171.1,184.8 L170.2,186.4 L169.3,188.0 L168.5,189.7 L167.8,191.3 L167.1,193.0 L166.4,194.7 L165.9,196.5 L165.3,198.2 L164.9,199.9 L164.5,201.7 L164.2,203.4 L163.9,205.1 L163.7,206.9 L163.5,208.6 L163.4,210.4 L163.4,212.1 L163.4,213.8 L163.5,215.5 L163.6,217.2 L163.8,218.8 L164.1,220.5 L164.4,222.1 L164.8,223.7 L165.3,225.3 L165.7,226.9 L166.3,228.4 L166.9,229.9 L167.6,231.3 L168.3,232.8 L169.0,234.1 L169.8,235.5 L170.7,236.8 L171.6,238.0 L172.6,239.2 L173.6,240.4 L174.6,241.5 L175.7,242.6 L176.9,243.6 L178.0,244.5 L179.2,245.5 L180.5,246.3 L181.8,247.1 L183.1,247.8 L184.5,248.5 L185.9,249.1 L187.3,249.7 L188.7,250.2 L190.2,250.7 L191.7,251.1 L193.3,251.4 L194.8,251.7 L196.4,251.9 L198.0,252.0 L199.6,252.1 L201.2,252.1 L202.9,252.1 L204.5,252.0 L206.2,251.9 L207.9,251.7 L209.6,251.5 L211.3,251.2 L213.0,250.8 L214.8,250.4 L216.5,250.0 L218.2,249.5 L220.0,249.0 L221.7,248.4 L223.5,247.8 L225.2,247.1 L226.9,246.4 L228.7,245.7 L230.4,244.9 L232.1,244.1 L233.8,243.3 L235.5,242.4 L237.2,241.6 L238.9,240.7 L240.6,239.8 L242.3,238.8 L243.9,237.9 L245.6,236.9 L247.2,236.0 L248.8,235.0 L250.4,234.0 L252.0,233.1 L253.6,232.1 L255.1,231.1 L256.6,230.2 L258.1,229.2 L259.6,228.3 L261.1,227.4 L262.5,226.5 L263.9,225.6 L265.3,224.8 L266.6,223.9 L268.0,223.1 L269.3,222.4 L270.6,221.6 L271.8,220.9 L273.0,220.2 L274.2,219.6 L275.4,219.0 L276.5,218.5 L277.6,218.0 L278.6,217.5 L279.7,217.1 L280.7,216.7 L281.6,216.4 L282.5,216.1 L283.4,215.9 L284.3,215.8 L285.1,215.6 L285.9,215.6 L286.6,215.6 L287.3,215.6 L287.9,215.7 L288.5,215.9 L289.1,216.1 L289.6,216.4 L290.1,216.7 L290.5,217.1 L290.9,217.5 L291.3,218.0 L291.6,218.5 L291.8,219.1 L292.1,219.7 L292.2,220.4 L292.3,221.1 L292.4,221.9 L292.4,222.7 L292.4,223.6 L292.3,224.5;M235.8,147.9 L234.9,147.8 L233.9,147.8 L232.9,147.8 L231.8,147.8 L230.7,147.9 L229.5,148.0 L228.3,148.1 L227.1,148.3 L225.8,148.5 L224.5,148.8 L223.1,149.1 L221.7,149.4 L220.3,149.8 L218.9,150.2 L217.4,150.6 L215.9,151.1 L214.4,151.6 L212.8,152.2 L211.3,152.8 L209.7,153.5 L208.2,154.2 L206.6,154.9 L205.0,155.7 L203.4,156.5 L201.8,157.4 L200.3,158.3 L198.7,159.2 L197.1,160.2 L195.6,161.2 L194.1,162.3 L192.5,163.4 L191.0,164.5 L189.6,165.7 L188.1,166.9 L186.7,168.2 L185.3,169.5 L183.9,170.8 L182.6,172.2 L181.3,173.6 L180.1,175.0 L178.8,176.5 L177.7,178.0 L176.5,179.5 L175.4,181.1 L174.4,182.7 L173.4,184.3 L172.5,185.9 L171.6,187.6 L170.8,189.3 L170.0,190.9 L169.2,192.7 L168.6,194.4 L168.0,196.1 L167.4,197.9 L166.9,199.6 L166.5,201.4 L166.1,203.2 L165.8,204.9 L165.5,206.7 L165.3,208.5 L165.2,210.2 L165.1,212.0 L165.1,213.8 L165.2,215.5 L165.3,217.2 L165.4,219.0 L165.7,220.7 L166.0,222.3 L166.3,224.0 L166.7,225.6 L167.2,227.2 L167.7,228.8 L168.3,230.4 L168.9,231.9 L169.6,233.4 L170.4,234.8 L171.2,236.2 L172.0,237.6 L172.9,238.9 L173.9,240.2 L174.9,241.4 L175.9,242.6 L177.0,243.8 L178.1,244.9 L179.3,245.9 L180.5,246.9 L181.7,247.8 L183.0,248.7 L184.3,249.5 L185.7,250.3 L187.1,251.0 L188.5,251.6 L189.9,252.2 L191.4,252.7 L192.9,253.2 L194.5,253.6 L196.0,253.9 L197.6,254.2 L199.2,254.4 L200.8,254.6 L202.4,254.7 L204.0,254.7 L205.7,254.6 L207.3,254.6 L209.0,254.4 L210.7,254.2 L212.4,253.9 L214.1,253.6 L215.8,253.2 L217.5,252.8 L219.2,252.3 L220.9,251.7 L222.6,251.2 L224.3,250.5 L226.0,249.8 L227.7,249.1 L229.4,248.3 L231.1,247.5 L232.7,246.7 L234.4,245.8 L236.1,244.8 L237.7,243.9 L239.3,242.9 L240.9,241.9 L242.6,240.8 L244.1,239.8 L245.7,238.7 L247.3,237.6 L248.8,236.5 L250.4,235.4 L251.9,234.2 L253.4,233.1 L254.8,232.0 L256.3,230.8 L257.7,229.7 L259.1,228.5 L260.5,227.4 L261.9,226.3 L263.2,225.2 L264.5,224.1 L265.8,223.0 L267.1,222.0 L268.3,220.9 L269.6,219.9 L270.8,219.0 L271.9,218.0 L273.1,217.1 L274.2,216.2 L275.3,215.4 L276.3,214.6 L277.4,213.8 L278.4,213.1 L279.3,212.5 L280.3,211.8 L281.2,211.3 L282.1,210.7 L282.9,210.3 L283.8,209.9 L284.5,209.5 L285.3,209.2 L286.0,208.9 L286.7,208.7 L287.4,208.6 L288.0,208.5 L288.6,208.5 L289.2,208.5 L289.7,208.6 L290.2,208.8 L290.6,209.0 L291.0,209.2 L291.4,209.6 L291.7,210.0 L292.0,210.4 L292.3,210.9 L292.5,211.5 L292.7,212.1 L292.8,212.7 L292.9,213.5;M228.3,147.1 L227.5,147.1 L226.6,147.2 L225.7,147.3 L224.7,147.5 L223.7,147.7 L222.6,147.9 L221.5,148.2 L220.4,148.5 L219.2,148.8 L218.0,149.2 L216.8,149.6 L215.5,150.1 L214.2,150.6 L212.9,151.2 L211.5,151.8 L210.1,152.5 L208.8,153.2 L207.3,153.9 L205.9,154.7 L204.5,155.5 L203.1,156.4 L201.6,157.3 L200.2,158.2 L198.8,159.2 L197.3,160.2 L195.9,161.3 L194.5,162.4 L193.1,163.6 L191.7,164.8 L190.3,166.0 L188.9,167.3 L187.6,168.6 L186.3,169.9 L185.0,171.3 L183.8,172.7 L182.5,174.2 L181.3,175.6 L180.2,177.2 L179.1,178.7 L178.0,180.3 L177.0,181.9 L176.0,183.5 L175.0,185.1 L174.1,186.8 L173.3,188.5 L172.5,190.2 L171.7,191.9 L171.0,193.7 L170.4,195.4 L169.8,197.2 L169.3,199.0 L168.8,200.8 L168.4,202.6 L168.0,204.4 L167.8,206.2 L167.5,208.0 L167.3,209.8 L167.2,211.6 L167.2,213.4 L167.2,215.1 L167.3,216.9 L167.4,218.7 L167.6,220.4 L167.8,222.1 L168.2,223.9 L168.5,225.5 L169.0,227.2 L169.5,228.8 L170.0,230.4 L170.6,232.0 L171.3,233.6 L172.0,235.1 L172.8,236.6 L173.6,238.0 L174.5,239.4 L175.4,240.7 L176.4,242.0 L177.4,243.3 L178.5,244.5 L179.6,245.7 L180.7,246.8 L181.9,247.9 L183.2,248.9 L184.4,249.8 L185.8,250.7 L187.1,251.6 L188.5,252.4 L189.9,253.1 L191.3,253.7 L192.8,254.3 L194.3,254.9 L195.8,255.4 L197.4,255.8 L198.9,256.1 L200.5,256.4 L202.1,256.6 L203.8,256.8 L205.4,256.9 L207.0,256.9 L208.7,256.9 L210.4,256.8 L212.0,256.6 L213.7,256.4 L215.4,256.1 L217.1,255.8 L218.8,255.4 L220.4,254.9 L222.1,254.4 L223.8,253.8 L225.5,253.2 L227.1,252.5 L228.8,251.8 L230.5,251.0 L232.1,250.2 L233.7,249.3 L235.4,248.4 L237.0,247.4 L238.6,246.4 L240.1,245.4 L241.7,244.3 L243.3,243.2 L244.8,242.0 L246.3,240.9 L247.8,239.7 L249.3,238.5 L250.7,237.2 L252.2,236.0 L253.6,234.7 L255.0,233.4 L256.3,232.1 L257.7,230.9 L259.0,229.6 L260.3,228.3 L261.6,227.0 L262.9,225.7 L264.1,224.4 L265.3,223.1 L266.5,221.8 L267.6,220.6 L268.8,219.4 L269.9,218.2 L271.0,217.0 L272.0,215.8 L273.1,214.7 L274.1,213.6 L275.1,212.5 L276.0,211.5 L277.0,210.5 L277.9,209.5 L278.8,208.6 L279.6,207.8 L280.4,207.0 L281.2,206.2 L282.0,205.5 L282.8,204.8 L283.5,204.2 L284.2,203.6 L284.9,203.1 L285.5,202.7 L286.1,202.3 L286.7,202.0 L287.3,201.7 L287.8,201.5 L288.3,201.3 L288.8,201.3 L289.3,201.2 L289.7,201.3 L290.1,201.4 L290.5,201.5 L290.8,201.8 L291.1,202.1 L291.4,202.4 L291.6,202.8 L291.8,203.3 L292.0,203.8 L292.2,204.4;M220.7,147.2 L220.0,147.3 L219.2,147.4 L218.4,147.7 L217.6,147.9 L216.7,148.2 L215.8,148.5 L214.8,148.9 L213.8,149.4 L212.7,149.8 L211.7,150.4 L210.5,150.9 L209.4,151.6 L208.3,152.2 L207.1,152.9 L205.9,153.7 L204.6,154.5 L203.4,155.3 L202.2,156.2 L200.9,157.1 L199.6,158.1 L198.4,159.1 L197.1,160.2 L195.8,161.3 L194.6,162.4 L193.3,163.6 L192.0,164.8 L190.8,166.1 L189.6,167.4 L188.3,168.7 L187.1,170.1 L186.0,171.5 L184.8,173.0 L183.7,174.5 L182.6,176.0 L181.5,177.5 L180.5,179.1 L179.5,180.7 L178.5,182.3 L177.6,184.0 L176.7,185.7 L175.9,187.4 L175.1,189.1 L174.4,190.8 L173.7,192.6 L173.0,194.4 L172.4,196.2 L171.9,198.0 L171.4,199.8 L171.0,201.6 L170.6,203.4 L170.3,205.3 L170.0,207.1 L169.8,208.9 L169.7,210.7 L169.6,212.6 L169.5,214.4 L169.6,216.2 L169.7,218.0 L169.8,219.8 L170.0,221.5 L170.3,223.3 L170.7,225.0 L171.0,226.7 L171.5,228.4 L172.0,230.1 L172.6,231.7 L173.2,233.3 L173.9,234.9 L174.6,236.4 L175.4,237.9 L176.3,239.4 L177.2,240.8 L178.1,242.2 L179.1,243.5 L180.2,244.8 L181.2,246.0 L182.4,247.2 L183.6,248.4 L184.8,249.5 L186.1,250.5 L187.4,251.5 L188.7,252.4 L190.1,253.2 L191.5,254.0 L192.9,254.8 L194.4,255.5 L195.9,256.1 L197.4,256.6 L198.9,257.1 L200.5,257.6 L202.1,257.9 L203.7,258.2 L205.3,258.5 L206.9,258.6 L208.6,258.7 L210.2,258.8 L211.9,258.7 L213.5,258.6 L215.2,258.5 L216.9,258.2 L218.6,258.0 L220.2,257.6 L221.9,257.2 L223.6,256.7 L225.3,256.2 L226.9,255.6 L228.6,255.0 L230.2,254.2 L231.8,253.5 L233.5,252.7 L235.1,251.8 L236.7,250.9 L238.2,249.9 L239.8,248.9 L241.3,247.9 L242.8,246.8 L244.3,245.6 L245.8,244.4 L247.3,243.2 L248.7,242.0 L250.1,240.7 L251.5,239.4 L252.9,238.1 L254.2,236.7 L255.6,235.4 L256.9,234.0 L258.1,232.6 L259.4,231.1 L260.6,229.7 L261.8,228.3 L263.0,226.8 L264.1,225.4 L265.2,224.0 L266.3,222.5 L267.4,221.1 L268.4,219.7 L269.4,218.3 L270.4,216.9 L271.3,215.5 L272.3,214.2 L273.2,212.9 L274.1,211.6 L274.9,210.3 L275.8,209.1 L276.6,207.9 L277.4,206.7 L278.1,205.6 L278.9,204.5 L279.6,203.4 L280.3,202.5 L280.9,201.5 L281.6,200.6 L282.2,199.7 L282.8,199.0 L283.4,198.2 L283.9,197.5 L284.5,196.9 L285.0,196.3 L285.5,195.8 L285.9,195.4 L286.4,195.0 L286.8,194.6 L287.2,194.4 L287.6,194.2 L288.0,194.1 L288.3,194.0 L288.6,194.0 L288.9,194.0 L289.2,194.2 L289.5,194.4 L289.7,194.6 L289.9,195.0 L290.1,195.3;M213.2,148.1 L212.6,148.3 L212.0,148.5 L211.3,148.8 L210.6,149.1 L209.8,149.5 L209.0,150.0 L208.2,150.5 L207.3,151.0 L206.5,151.6 L205.5,152.2 L204.6,152.9 L203.6,153.7 L202.6,154.4 L201.6,155.3 L200.6,156.1 L199.5,157.1 L198.4,158.0 L197.4,159.1 L196.3,160.1 L195.2,161.2 L194.1,162.4 L193.0,163.6 L191.9,164.8 L190.9,166.1 L189.8,167.4 L188.7,168.8 L187.7,170.2 L186.6,171.6 L185.6,173.1 L184.6,174.6 L183.7,176.1 L182.7,177.7 L181.8,179.3 L180.9,180.9 L180.0,182.5 L179.2,184.2 L178.4,185.9 L177.7,187.7 L177.0,189.4 L176.3,191.2 L175.7,193.0 L175.1,194.8 L174.6,196.6 L174.1,198.4 L173.7,200.2 L173.3,202.1 L173.0,203.9 L172.7,205.8 L172.5,207.6 L172.3,209.5 L172.2,211.4 L172.1,213.2 L172.1,215.0 L172.2,216.9 L172.3,218.7 L172.5,220.5 L172.8,222.3 L173.1,224.1 L173.4,225.8 L173.8,227.6 L174.3,229.3 L174.8,231.0 L175.4,232.6 L176.1,234.2 L176.8,235.8 L177.5,237.4 L178.3,238.9 L179.2,240.4 L180.1,241.8 L181.1,243.2 L182.1,244.6 L183.2,245.9 L184.3,247.2 L185.4,248.4 L186.6,249.5 L187.9,250.6 L189.1,251.7 L190.5,252.7 L191.8,253.6 L193.2,254.5 L194.6,255.3 L196.1,256.1 L197.6,256.8 L199.1,257.4 L200.6,258.0 L202.2,258.5 L203.7,258.9 L205.3,259.3 L206.9,259.6 L208.6,259.9 L210.2,260.1 L211.9,260.2 L213.5,260.2 L215.2,260.2 L216.9,260.1 L218.5,260.0 L220.2,259.7 L221.9,259.5 L223.6,259.1 L225.2,258.7 L226.9,258.2 L228.5,257.7 L230.2,257.1 L231.8,256.4 L233.4,255.7 L235.0,254.9 L236.6,254.1 L238.2,253.2 L239.8,252.3 L241.3,251.3 L242.8,250.2 L244.3,249.1 L245.8,248.0 L247.2,246.8 L248.6,245.6 L250.0,244.3 L251.4,243.0 L252.7,241.7 L254.1,240.3 L255.3,238.9 L256.6,237.5 L257.8,236.0 L259.0,234.6 L260.2,233.1 L261.3,231.6 L262.5,230.0 L263.5,228.5 L264.6,226.9 L265.6,225.4 L266.6,223.8 L267.6,222.3 L268.5,220.7 L269.4,219.2 L270.3,217.6 L271.1,216.1 L272.0,214.6 L272.7,213.1 L273.5,211.6 L274.3,210.1 L275.0,208.7 L275.7,207.3 L276.3,205.9 L277.0,204.5 L277.6,203.2 L278.2,201.9 L278.8,200.7 L279.3,199.5 L279.8,198.3 L280.3,197.2 L280.8,196.1 L281.3,195.1 L281.7,194.2 L282.2,193.3 L282.6,192.4 L283.0,191.6 L283.4,190.9 L283.7,190.2 L284.1,189.6 L284.4,189.0 L284.7,188.5 L285.0,188.1 L285.3,187.7 L285.5,187.4 L285.8,187.2 L286.0,187.0 L286.3,186.9 L286.5,186.9 L286.7,186.9 L286.8,187.0 L287.0,187.2;M206.4,149.6 L206.0,149.8 L205.5,150.1 L205.0,150.4 L204.4,150.7 L203.9,151.2 L203.3,151.6 L202.6,152.2 L201.9,152.7 L201.2,153.4 L200.5,154.0 L199.7,154.8 L199.0,155.6 L198.2,156.4 L197.3,157.3 L196.5,158.2 L195.7,159.2 L194.8,160.2 L193.9,161.3 L193.0,162.4 L192.2,163.6 L191.3,164.8 L190.4,166.1 L189.5,167.4 L188.6,168.8 L187.8,170.1 L186.9,171.6 L186.0,173.0 L185.2,174.5 L184.4,176.1 L183.6,177.6 L182.8,179.3 L182.1,180.9 L181.3,182.5 L180.6,184.2 L180.0,186.0 L179.3,187.7 L178.7,189.5 L178.2,191.2 L177.6,193.0 L177.2,194.9 L176.7,196.7 L176.3,198.5 L176.0,200.4 L175.7,202.2 L175.4,204.1 L175.2,206.0 L175.0,207.9 L174.9,209.7 L174.9,211.6 L174.9,213.5 L174.9,215.3 L175.0,217.2 L175.2,219.0 L175.4,220.9 L175.7,222.7 L176.0,224.5 L176.4,226.2 L176.8,228.0 L177.3,229.7 L177.9,231.4 L178.5,233.1 L179.2,234.8 L179.9,236.4 L180.7,237.9 L181.5,239.5 L182.4,241.0 L183.3,242.5 L184.3,243.9 L185.3,245.2 L186.4,246.6 L187.5,247.9 L188.7,249.1 L189.9,250.3 L191.1,251.4 L192.4,252.5 L193.7,253.5 L195.1,254.4 L196.5,255.3 L197.9,256.2 L199.4,257.0 L200.9,257.7 L202.4,258.3 L204.0,258.9 L205.5,259.4 L207.1,259.9 L208.7,260.3 L210.3,260.6 L212.0,260.9 L213.6,261.1 L215.3,261.2 L216.9,261.3 L218.6,261.3 L220.3,261.2 L222.0,261.0 L223.6,260.8 L225.3,260.6 L227.0,260.2 L228.6,259.8 L230.3,259.3 L231.9,258.8 L233.6,258.2 L235.2,257.5 L236.8,256.8 L238.4,256.0 L239.9,255.2 L241.5,254.3 L243.0,253.3 L244.5,252.3 L246.0,251.3 L247.4,250.1 L248.9,249.0 L250.3,247.8 L251.6,246.5 L253.0,245.2 L254.3,243.9 L255.5,242.5 L256.8,241.1 L258.0,239.6 L259.2,238.2 L260.3,236.7 L261.4,235.1 L262.5,233.6 L263.6,232.0 L264.6,230.4 L265.5,228.8 L266.5,227.1 L267.4,225.5 L268.3,223.8 L269.1,222.2 L269.9,220.5 L270.7,218.9 L271.5,217.2 L272.2,215.6 L272.8,213.9 L273.5,212.3 L274.1,210.7 L274.7,209.1 L275.3,207.5 L275.8,205.9 L276.3,204.4 L276.8,202.9 L277.3,201.4 L277.7,200.0 L278.1,198.6 L278.5,197.2 L278.9,195.8 L279.2,194.6 L279.6,193.3 L279.9,192.1 L280.2,190.9 L280.4,189.8 L280.7,188.8 L280.9,187.8 L281.2,186.8 L281.4,185.9 L281.6,185.1 L281.8,184.3 L281.9,183.6 L282.1,183.0 L282.3,182.4 L282.4,181.9 L282.6,181.4 L282.7,181.0 L282.8,180.7 L282.9,180.4 L283.0,180.3 L283.2,180.1 L283.2,180.1 L283.3,180.1;M199.6,152.0 L199.3,152.1 L199.0,152.4 L198.7,152.7 L198.3,153.0 L197.9,153.5 L197.5,153.9 L197.0,154.5 L196.5,155.0 L196.0,155.7 L195.5,156.4 L195.0,157.1 L194.4,157.9 L193.8,158.8 L193.2,159.7 L192.6,160.7 L191.9,161.7 L191.3,162.8 L190.6,163.9 L189.9,165.1 L189.3,166.3 L188.6,167.5 L187.9,168.9 L187.3,170.2 L186.6,171.6 L185.9,173.0 L185.3,174.5 L184.7,176.0 L184.0,177.6 L183.4,179.2 L182.8,180.8 L182.3,182.4 L181.7,184.1 L181.2,185.8 L180.7,187.5 L180.2,189.3 L179.8,191.1 L179.4,192.9 L179.0,194.7 L178.7,196.5 L178.4,198.4 L178.2,200.2 L177.9,202.1 L177.8,204.0 L177.6,205.9 L177.6,207.7 L177.5,209.6 L177.6,211.5 L177.6,213.4 L177.7,215.3 L177.9,217.1 L178.1,219.0 L178.4,220.8 L178.7,222.7 L179.1,224.5 L179.5,226.3 L180.0,228.0 L180.5,229.8 L181.1,231.5 L181.7,233.2 L182.4,234.9 L183.2,236.5 L184.0,238.1 L184.8,239.6 L185.7,241.2 L186.6,242.6 L187.6,244.1 L188.7,245.5 L189.8,246.8 L190.9,248.1 L192.1,249.4 L193.3,250.6 L194.5,251.7 L195.8,252.8 L197.2,253.8 L198.5,254.8 L200.0,255.7 L201.4,256.6 L202.9,257.4 L204.4,258.1 L205.9,258.8 L207.4,259.4 L209.0,259.9 L210.6,260.4 L212.2,260.8 L213.8,261.2 L215.5,261.5 L217.1,261.7 L218.8,261.8 L220.4,261.9 L222.1,261.9 L223.8,261.8 L225.5,261.7 L227.1,261.5 L228.8,261.2 L230.5,260.9 L232.1,260.5 L233.8,260.0 L235.4,259.5 L237.0,258.9 L238.6,258.3 L240.2,257.5 L241.8,256.8 L243.3,255.9 L244.8,255.0 L246.3,254.1 L247.8,253.0 L249.2,252.0 L250.7,250.9 L252.0,249.7 L253.4,248.5 L254.7,247.2 L256.0,245.9 L257.3,244.5 L258.5,243.1 L259.7,241.7 L260.8,240.2 L261.9,238.7 L263.0,237.1 L264.0,235.6 L265.0,234.0 L266.0,232.3 L266.9,230.7 L267.8,229.0 L268.6,227.3 L269.4,225.6 L270.2,223.9 L270.9,222.2 L271.6,220.4 L272.3,218.7 L272.9,217.0 L273.5,215.2 L274.0,213.5 L274.5,211.8 L275.0,210.1 L275.5,208.3 L275.9,206.7 L276.3,205.0 L276.6,203.3 L276.9,201.7 L277.2,200.1 L277.5,198.5 L277.8,197.0 L278.0,195.4 L278.2,194.0 L278.4,192.5 L278.5,191.1 L278.7,189.7 L278.8,188.4 L278.9,187.1 L279.0,185.9 L279.0,184.7 L279.1,183.6 L279.1,182.5 L279.2,181.5 L279.2,180.6 L279.2,179.7 L279.2,178.8 L279.2,178.0 L279.2,177.3 L279.2,176.7 L279.2,176.1 L279.2,175.5 L279.2,175.1 L279.1,174.7 L279.1,174.3 L279.1,174.1 L279.1,173.9 L279.1,173.8;M192.9,155.1 L192.8,155.2 L192.7,155.4 L192.5,155.7 L192.3,156.0 L192.1,156.4 L191.8,156.9 L191.6,157.4 L191.3,158.0 L191.0,158.6 L190.7,159.3 L190.3,160.0 L189.9,160.8 L189.5,161.7 L189.2,162.6 L188.7,163.6 L188.3,164.6 L187.9,165.7 L187.5,166.8 L187.0,168.0 L186.6,169.2 L186.1,170.5 L185.7,171.8 L185.2,173.2 L184.8,174.6 L184.3,176.1 L183.9,177.6 L183.5,179.1 L183.1,180.7 L182.7,182.3 L182.4,183.9 L182.0,185.6 L181.7,187.3 L181.4,189.0 L181.1,190.8 L180.8,192.6 L180.6,194.4 L180.4,196.2 L180.2,198.0 L180.1,199.8 L180.0,201.7 L180.0,203.6 L180.0,205.4 L180.0,207.3 L180.0,209.2 L180.1,211.1 L180.3,213.0 L180.5,214.8 L180.7,216.7 L181.0,218.6 L181.4,220.4 L181.7,222.3 L182.2,224.1 L182.6,225.9 L183.2,227.7 L183.7,229.4 L184.4,231.2 L185.0,232.9 L185.8,234.5 L186.5,236.2 L187.4,237.8 L188.2,239.4 L189.2,240.9 L190.1,242.4 L191.1,243.8 L192.2,245.3 L193.3,246.6 L194.4,247.9 L195.6,249.2 L196.8,250.4 L198.1,251.6 L199.4,252.7 L200.7,253.7 L202.1,254.7 L203.5,255.7 L205.0,256.6 L206.4,257.4 L207.9,258.1 L209.5,258.8 L211.0,259.4 L212.6,260.0 L214.2,260.5 L215.8,260.9 L217.4,261.3 L219.0,261.6 L220.7,261.8 L222.3,262.0 L224.0,262.1 L225.6,262.1 L227.3,262.0 L229.0,261.9 L230.6,261.7 L232.3,261.5 L234.0,261.2 L235.6,260.8 L237.2,260.3 L238.9,259.8 L240.5,259.2 L242.0,258.6 L243.6,257.9 L245.2,257.1 L246.7,256.3 L248.2,255.4 L249.7,254.4 L251.1,253.4 L252.5,252.3 L253.9,251.2 L255.3,250.0 L256.6,248.8 L257.9,247.5 L259.1,246.2 L260.3,244.8 L261.5,243.4 L262.6,242.0 L263.7,240.5 L264.8,239.0 L265.8,237.4 L266.8,235.8 L267.7,234.2 L268.6,232.5 L269.4,230.8 L270.2,229.1 L271.0,227.4 L271.7,225.7 L272.3,223.9 L273.0,222.1 L273.5,220.3 L274.1,218.5 L274.6,216.8 L275.1,215.0 L275.5,213.2 L275.9,211.4 L276.2,209.6 L276.5,207.8 L276.8,206.0 L277.0,204.3 L277.2,202.5 L277.4,200.8 L277.5,199.1 L277.6,197.4 L277.7,195.8 L277.8,194.1 L277.8,192.5 L277.8,191.0 L277.8,189.4 L277.8,187.9 L277.7,186.5 L277.6,185.1 L277.5,183.7 L277.4,182.4 L277.3,181.1 L277.1,179.9 L277.0,178.7 L276.8,177.6 L276.7,176.5 L276.5,175.5 L276.3,174.6 L276.1,173.7 L275.9,172.8 L275.7,172.1 L275.6,171.4 L275.4,170.7 L275.2,170.1 L275.0,169.6 L274.8,169.2 L274.6,168.8 L274.5,168.5 L274.3,168.2;M186.5,159.0 L186.5,159.1 L186.6,159.2 L186.6,159.5 L186.5,159.7 L186.5,160.1 L186.4,160.5 L186.3,160.9 L186.2,161.5 L186.1,162.1 L186.0,162.7 L185.8,163.4 L185.7,164.2 L185.5,165.1 L185.3,166.0 L185.1,166.9 L184.9,167.9 L184.7,169.0 L184.5,170.1 L184.3,171.3 L184.1,172.5 L183.8,173.8 L183.6,175.1 L183.4,176.4 L183.2,177.9 L183.0,179.3 L182.8,180.8 L182.6,182.3 L182.4,183.9 L182.3,185.5 L182.1,187.1 L182.0,188.8 L181.9,190.5 L181.8,192.2 L181.8,194.0 L181.7,195.7 L181.7,197.5 L181.7,199.3 L181.8,201.2 L181.9,203.0 L182.0,204.8 L182.1,206.7 L182.3,208.5 L182.5,210.4 L182.8,212.3 L183.1,214.1 L183.4,216.0 L183.8,217.8 L184.2,219.7 L184.7,221.5 L185.2,223.3 L185.7,225.1 L186.3,226.9 L187.0,228.7 L187.6,230.4 L188.4,232.1 L189.1,233.8 L189.9,235.4 L190.8,237.1 L191.7,238.6 L192.7,240.2 L193.6,241.7 L194.7,243.2 L195.8,244.6 L196.9,246.0 L198.0,247.3 L199.2,248.6 L200.5,249.8 L201.7,251.0 L203.0,252.1 L204.4,253.2 L205.8,254.2 L207.2,255.2 L208.6,256.1 L210.1,256.9 L211.6,257.7 L213.1,258.4 L214.6,259.0 L216.2,259.6 L217.8,260.1 L219.4,260.6 L221.0,260.9 L222.6,261.2 L224.2,261.5 L225.9,261.7 L227.5,261.8 L229.2,261.8 L230.9,261.8 L232.5,261.7 L234.2,261.5 L235.8,261.3 L237.4,261.0 L239.1,260.6 L240.7,260.2 L242.3,259.7 L243.9,259.1 L245.5,258.5 L247.0,257.8 L248.5,257.0 L250.0,256.2 L251.5,255.3 L253.0,254.4 L254.4,253.4 L255.8,252.3 L257.1,251.2 L258.5,250.0 L259.8,248.8 L261.0,247.5 L262.2,246.2 L263.4,244.8 L264.5,243.4 L265.6,242.0 L266.7,240.5 L267.7,238.9 L268.6,237.4 L269.5,235.8 L270.4,234.1 L271.2,232.4 L272.0,230.8 L272.7,229.0 L273.4,227.3 L274.0,225.5 L274.6,223.7 L275.1,221.9 L275.6,220.1 L276.1,218.3 L276.5,216.5 L276.8,214.6 L277.1,212.8 L277.4,211.0 L277.6,209.1 L277.8,207.3 L277.9,205.5 L278.1,203.7 L278.1,201.9 L278.1,200.1 L278.1,198.3 L278.1,196.5 L278.0,194.8 L277.9,193.1 L277.8,191.4 L277.6,189.8 L277.4,188.2 L277.2,186.6 L277.0,185.0 L276.7,183.5 L276.4,182.0 L276.1,180.6 L275.8,179.2 L275.5,177.9 L275.1,176.6 L274.8,175.3 L274.4,174.1 L274.0,173.0 L273.7,171.9 L273.3,170.9 L272.9,169.9 L272.5,169.0 L272.1,168.1 L271.8,167.3 L271.4,166.6 L271.0,165.9 L270.7,165.3 L270.3,164.7 L270.0,164.2 L269.6,163.8 L269.3,163.4;M180.3,163.8 L180.5,163.7 L180.7,163.7 L180.8,163.8 L181.0,163.9 L181.1,164.1 L181.2,164.4 L181.3,164.7 L181.4,165.1 L181.5,165.6 L181.6,166.1 L181.6,166.7 L181.7,167.4 L181.7,168.1 L181.7,168.9 L181.8,169.8 L181.8,170.7 L181.8,171.6 L181.8,172.6 L181.8,173.7 L181.8,174.9 L181.8,176.0 L181.8,177.3 L181.8,178.5 L181.8,179.9 L181.8,181.3 L181.9,182.7 L181.9,184.1 L181.9,185.6 L182.0,187.2 L182.1,188.7 L182.2,190.4 L182.3,192.0 L182.4,193.7 L182.5,195.4 L182.7,197.1 L182.9,198.8 L183.1,200.6 L183.3,202.3 L183.6,204.1 L183.9,205.9 L184.2,207.8 L184.6,209.6 L185.0,211.4 L185.4,213.2 L185.8,215.0 L186.3,216.9 L186.8,218.7 L187.4,220.5 L188.0,222.3 L188.6,224.1 L189.3,225.8 L190.0,227.6 L190.8,229.3 L191.6,231.0 L192.4,232.7 L193.3,234.3 L194.2,235.9 L195.1,237.5 L196.1,239.1 L197.1,240.6 L198.2,242.1 L199.3,243.5 L200.5,244.9 L201.6,246.2 L202.9,247.5 L204.1,248.8 L205.4,249.9 L206.7,251.1 L208.1,252.2 L209.5,253.2 L210.9,254.2 L212.3,255.1 L213.8,255.9 L215.3,256.7 L216.8,257.4 L218.3,258.1 L219.9,258.7 L221.4,259.2 L223.0,259.7 L224.6,260.1 L226.2,260.4 L227.8,260.7 L229.5,260.9 L231.1,261.0 L232.7,261.1 L234.4,261.1 L236.0,261.0 L237.7,260.9 L239.3,260.6 L240.9,260.4 L242.5,260.0 L244.1,259.6 L245.7,259.1 L247.3,258.6 L248.8,257.9 L250.4,257.3 L251.9,256.5 L253.3,255.7 L254.8,254.8 L256.2,253.9 L257.6,252.9 L259.0,251.9 L260.3,250.8 L261.6,249.6 L262.9,248.4 L264.1,247.1 L265.3,245.8 L266.4,244.5 L267.5,243.1 L268.5,241.6 L269.5,240.1 L270.5,238.6 L271.4,237.0 L272.3,235.4 L273.1,233.8 L273.8,232.1 L274.6,230.4 L275.2,228.7 L275.8,226.9 L276.4,225.2 L276.9,223.4 L277.4,221.6 L277.8,219.7 L278.1,217.9 L278.4,216.1 L278.7,214.2 L278.9,212.3 L279.1,210.5 L279.2,208.6 L279.3,206.8 L279.3,204.9 L279.3,203.1 L279.2,201.2 L279.1,199.4 L279.0,197.6 L278.8,195.8 L278.6,194.0 L278.3,192.2 L278.0,190.5 L277.7,188.8 L277.4,187.1 L277.0,185.5 L276.6,183.9 L276.2,182.3 L275.7,180.7 L275.2,179.2 L274.7,177.8 L274.2,176.3 L273.7,174.9 L273.1,173.6 L272.6,172.3 L272.0,171.1 L271.4,169.9 L270.8,168.7 L270.3,167.6 L269.7,166.6 L269.1,165.6 L268.5,164.7 L267.9,163.8 L267.4,163.0 L266.8,162.3 L266.2,161.6 L265.7,161.0 L265.2,160.4 L264.7,159.9 L264.2,159.5;M174.5,169.5 L174.8,169.3 L175.1,169.2 L175.3,169.1 L175.6,169.0 L175.9,169.1 L176.2,169.2 L176.4,169.4 L176.7,169.6 L176.9,169.9 L177.2,170.3 L177.4,170.8 L177.6,171.3 L177.9,171.9 L178.1,172.5 L178.3,173.2 L178.5,174.0 L178.8,174.8 L179.0,175.7 L179.2,176.7 L179.4,177.7 L179.6,178.7 L179.8,179.9 L180.1,181.0 L180.3,182.3 L180.5,183.5 L180.8,184.8 L181.0,186.2 L181.3,187.6 L181.6,189.0 L181.8,190.5 L182.1,192.0 L182.5,193.6 L182.8,195.2 L183.1,196.8 L183.5,198.4 L183.9,200.1 L184.3,201.8 L184.7,203.5 L185.2,205.2 L185.7,206.9 L186.2,208.7 L186.7,210.4 L187.3,212.2 L187.9,214.0 L188.5,215.7 L189.1,217.5 L189.8,219.3 L190.5,221.0 L191.2,222.8 L192.0,224.5 L192.8,226.2 L193.7,227.9 L194.5,229.6 L195.5,231.2 L196.4,232.9 L197.4,234.5 L198.4,236.0 L199.4,237.6 L200.5,239.1 L201.6,240.6 L202.8,242.0 L204.0,243.4 L205.2,244.7 L206.4,246.0 L207.7,247.3 L209.0,248.4 L210.3,249.6 L211.7,250.7 L213.1,251.7 L214.5,252.7 L216.0,253.6 L217.4,254.5 L218.9,255.3 L220.4,256.1 L222.0,256.7 L223.5,257.4 L225.1,257.9 L226.6,258.4 L228.2,258.8 L229.8,259.2 L231.4,259.5 L233.0,259.7 L234.7,259.8 L236.3,259.9 L237.9,259.9 L239.5,259.9 L241.1,259.7 L242.7,259.5 L244.3,259.3 L245.9,259.0 L247.5,258.6 L249.0,258.1 L250.6,257.6 L252.1,257.0 L253.6,256.3 L255.1,255.6 L256.5,254.8 L258.0,253.9 L259.4,253.0 L260.7,252.1 L262.1,251.0 L263.4,250.0 L264.6,248.8 L265.9,247.6 L267.0,246.4 L268.2,245.1 L269.3,243.7 L270.3,242.3 L271.4,240.9 L272.3,239.4 L273.2,237.9 L274.1,236.4 L274.9,234.8 L275.7,233.1 L276.4,231.5 L277.1,229.8 L277.7,228.1 L278.2,226.3 L278.7,224.6 L279.2,222.8 L279.6,221.0 L279.9,219.1 L280.2,217.3 L280.5,215.4 L280.6,213.6 L280.8,211.7 L280.9,209.9 L280.9,208.0 L280.9,206.1 L280.8,204.2 L280.7,202.4 L280.5,200.5 L280.3,198.7 L280.0,196.9 L279.7,195.0 L279.4,193.2 L279.0,191.4 L278.6,189.7 L278.1,187.9 L277.6,186.2 L277.1,184.5 L276.5,182.9 L275.9,181.3 L275.3,179.7 L274.7,178.1 L274.0,176.6 L273.3,175.1 L272.6,173.7 L271.9,172.3 L271.1,170.9 L270.4,169.6 L269.6,168.3 L268.8,167.1 L268.1,166.0 L267.3,164.8 L266.5,163.8 L265.7,162.8 L264.9,161.8 L264.2,160.9 L263.4,160.0 L262.6,159.3 L261.9,158.5 L261.1,157.8 L260.4,157.2 L259.7,156.7 L259.0,156.2;M169.1,176.3 L169.5,175.9 L169.9,175.5 L170.3,175.3 L170.7,175.1 L171.0,174.9 L171.4,174.9 L171.8,174.9 L172.2,175.0 L172.6,175.1 L173.0,175.3 L173.4,175.6 L173.7,176.0 L174.1,176.4 L174.5,176.8 L174.9,177.4 L175.3,178.0 L175.7,178.7 L176.1,179.4 L176.5,180.2 L176.9,181.1 L177.4,182.0 L177.8,183.0 L178.2,184.0 L178.6,185.1 L179.1,186.2 L179.5,187.4 L180.0,188.6 L180.5,189.9 L181.0,191.2 L181.5,192.6 L182.0,194.0 L182.5,195.4 L183.0,196.9 L183.6,198.4 L184.1,199.9 L184.7,201.5 L185.3,203.0 L186.0,204.6 L186.6,206.3 L187.3,207.9 L188.0,209.6 L188.7,211.2 L189.4,212.9 L190.2,214.6 L191.0,216.3 L191.8,218.0 L192.6,219.7 L193.5,221.3 L194.4,223.0 L195.3,224.7 L196.2,226.3 L197.2,227.9 L198.2,229.6 L199.2,231.1 L200.3,232.7 L201.4,234.3 L202.5,235.8 L203.7,237.2 L204.8,238.7 L206.0,240.1 L207.3,241.5 L208.5,242.8 L209.8,244.1 L211.1,245.3 L212.5,246.5 L213.8,247.7 L215.2,248.8 L216.6,249.8 L218.1,250.8 L219.5,251.8 L221.0,252.6 L222.5,253.5 L224.0,254.2 L225.5,254.9 L227.1,255.5 L228.6,256.1 L230.2,256.6 L231.8,257.1 L233.4,257.4 L234.9,257.7 L236.5,258.0 L238.1,258.2 L239.7,258.3 L241.3,258.3 L242.9,258.3 L244.5,258.2 L246.1,258.0 L247.6,257.8 L249.2,257.5 L250.8,257.1 L252.3,256.6 L253.8,256.1 L255.3,255.6 L256.8,254.9 L258.2,254.2 L259.6,253.5 L261.0,252.6 L262.4,251.8 L263.7,250.8 L265.0,249.8 L266.3,248.7 L267.5,247.6 L268.7,246.5 L269.9,245.2 L271.0,244.0 L272.0,242.6 L273.1,241.3 L274.0,239.8 L275.0,238.4 L275.8,236.9 L276.7,235.3 L277.4,233.8 L278.2,232.2 L278.8,230.5 L279.5,228.8 L280.0,227.1 L280.5,225.4 L281.0,223.7 L281.4,221.9 L281.7,220.1 L282.0,218.3 L282.2,216.4 L282.4,214.6 L282.5,212.8 L282.6,210.9 L282.6,209.0 L282.6,207.2 L282.5,205.3 L282.3,203.4 L282.1,201.6 L281.8,199.7 L281.5,197.9 L281.2,196.0 L280.8,194.2 L280.3,192.4 L279.8,190.6 L279.3,188.8 L278.7,187.1 L278.1,185.4 L277.4,183.7 L276.7,182.0 L276.0,180.4 L275.3,178.7 L274.5,177.2 L273.6,175.6 L272.8,174.1 L271.9,172.6 L271.0,171.2 L270.1,169.8 L269.2,168.5 L268.3,167.2 L267.3,165.9 L266.3,164.7 L265.4,163.5 L264.4,162.4 L263.4,161.3 L262.4,160.3 L261.4,159.3 L260.5,158.4 L259.5,157.6 L258.5,156.8 L257.6,156.0 L256.7,155.3 L255.7,154.7 L254.8,154.1 L253.9,153.6 L253.1,153.1;M164.2,184.6 L164.6,183.9 L165.0,183.4 L165.4,182.8 L165.8,182.4 L166.3,182.0 L166.7,181.7 L167.2,181.4 L167.6,181.3 L168.1,181.2 L168.6,181.1 L169.1,181.1 L169.6,181.2 L170.1,181.4 L170.7,181.6 L171.2,181.9 L171.7,182.3 L172.3,182.7 L172.8,183.2 L173.4,183.8 L174.0,184.4 L174.6,185.1 L175.1,185.8 L175.7,186.6 L176.4,187.4 L177.0,188.4 L177.6,189.3 L178.3,190.3 L178.9,191.4 L179.6,192.5 L180.3,193.7 L180.9,194.9 L181.7,196.2 L182.4,197.4 L183.1,198.8 L183.9,200.1 L184.6,201.5 L185.4,203.0 L186.2,204.4 L187.0,205.9 L187.8,207.4 L188.7,208.9 L189.6,210.5 L190.5,212.0 L191.4,213.6 L192.3,215.2 L193.3,216.7 L194.2,218.3 L195.2,219.9 L196.3,221.5 L197.3,223.1 L198.4,224.6 L199.5,226.2 L200.6,227.7 L201.7,229.3 L202.9,230.8 L204.0,232.3 L205.3,233.7 L206.5,235.2 L207.7,236.6 L209.0,238.0 L210.3,239.3 L211.6,240.6 L213.0,241.9 L214.3,243.1 L215.7,244.3 L217.1,245.4 L218.6,246.5 L220.0,247.5 L221.5,248.5 L222.9,249.5 L224.4,250.3 L225.9,251.2 L227.5,251.9 L229.0,252.6 L230.5,253.3 L232.1,253.9 L233.6,254.4 L235.2,254.8 L236.8,255.2 L238.4,255.6 L239.9,255.8 L241.5,256.0 L243.1,256.2 L244.7,256.2 L246.2,256.2 L247.8,256.1 L249.3,256.0 L250.9,255.8 L252.4,255.5 L253.9,255.2 L255.4,254.7 L256.9,254.3 L258.3,253.7 L259.8,253.1 L261.2,252.4 L262.6,251.7 L263.9,250.9 L265.3,250.1 L266.6,249.1 L267.8,248.2 L269.1,247.1 L270.2,246.0 L271.4,244.9 L272.5,243.7 L273.6,242.5 L274.6,241.2 L275.6,239.8 L276.5,238.4 L277.4,237.0 L278.2,235.5 L279.0,234.0 L279.8,232.4 L280.4,230.9 L281.1,229.2 L281.7,227.6 L282.2,225.9 L282.6,224.2 L283.0,222.5 L283.4,220.7 L283.7,218.9 L283.9,217.1 L284.1,215.3 L284.2,213.5 L284.3,211.7 L284.3,209.8 L284.3,208.0 L284.1,206.1 L284.0,204.3 L283.8,202.4 L283.5,200.6 L283.2,198.7 L282.8,196.9 L282.3,195.1 L281.9,193.3 L281.3,191.5 L280.7,189.7 L280.1,187.9 L279.4,186.2 L278.7,184.5 L277.9,182.8 L277.1,181.1 L276.3,179.4 L275.4,177.8 L274.5,176.2 L273.5,174.7 L272.6,173.2 L271.5,171.7 L270.5,170.3 L269.5,168.9 L268.4,167.5 L267.3,166.2 L266.2,164.9 L265.0,163.7 L263.9,162.5 L262.7,161.3 L261.6,160.3 L260.4,159.2 L259.2,158.2 L258.1,157.3 L256.9,156.4 L255.8,155.5 L254.6,154.7 L253.5,154.0 L252.3,153.3 L251.2,152.7 L250.1,152.1 L249.1,151.6 L248.0,151.1 L247.0,150.7;M160.3,194.1 L160.7,193.2 L161.0,192.4 L161.4,191.6 L161.8,190.9 L162.2,190.3 L162.7,189.8 L163.2,189.3 L163.6,188.8 L164.2,188.5 L164.7,188.1 L165.2,187.9 L165.8,187.7 L166.4,187.6 L167.0,187.6 L167.6,187.6 L168.2,187.7 L168.9,187.9 L169.5,188.1 L170.2,188.4 L170.9,188.8 L171.6,189.2 L172.4,189.7 L173.1,190.2 L173.8,190.8 L174.6,191.5 L175.4,192.2 L176.2,193.0 L177.0,193.8 L177.8,194.7 L178.7,195.6 L179.5,196.6 L180.4,197.6 L181.3,198.7 L182.2,199.8 L183.1,201.0 L184.0,202.2 L185.0,203.4 L185.9,204.7 L186.9,206.0 L187.9,207.3 L188.9,208.7 L189.9,210.0 L191.0,211.4 L192.1,212.9 L193.1,214.3 L194.2,215.7 L195.4,217.2 L196.5,218.6 L197.7,220.1 L198.8,221.6 L200.0,223.0 L201.2,224.5 L202.5,225.9 L203.7,227.4 L205.0,228.8 L206.3,230.2 L207.6,231.6 L208.9,232.9 L210.2,234.3 L211.6,235.6 L213.0,236.9 L214.4,238.2 L215.8,239.4 L217.2,240.6 L218.7,241.7 L220.1,242.8 L221.6,243.9 L223.1,244.9 L224.6,245.9 L226.1,246.8 L227.6,247.7 L229.1,248.5 L230.7,249.3 L232.2,250.0 L233.8,250.6 L235.3,251.2 L236.9,251.7 L238.5,252.2 L240.0,252.6 L241.6,253.0 L243.2,253.2 L244.7,253.5 L246.3,253.6 L247.8,253.7 L249.4,253.7 L250.9,253.7 L252.4,253.5 L253.9,253.4 L255.4,253.1 L256.9,252.8 L258.4,252.4 L259.8,252.0 L261.2,251.5 L262.6,250.9 L264.0,250.2 L265.4,249.5 L266.7,248.8 L268.0,248.0 L269.2,247.1 L270.4,246.1 L271.6,245.1 L272.8,244.1 L273.9,243.0 L275.0,241.8 L276.0,240.6 L277.0,239.3 L277.9,238.0 L278.8,236.6 L279.6,235.2 L280.4,233.8 L281.2,232.3 L281.9,230.8 L282.5,229.2 L283.1,227.6 L283.6,226.0 L284.1,224.4 L284.5,222.7 L284.9,221.0 L285.2,219.2 L285.5,217.5 L285.7,215.7 L285.8,213.9 L285.9,212.1 L285.9,210.3 L285.8,208.5 L285.7,206.7 L285.6,204.9 L285.4,203.0 L285.1,201.2 L284.7,199.4 L284.4,197.6 L283.9,195.7 L283.4,193.9 L282.9,192.2 L282.3,190.4 L281.6,188.6 L280.9,186.9 L280.1,185.1 L279.3,183.4 L278.5,181.8 L277.6,180.1 L276.6,178.5 L275.7,176.9 L274.6,175.3 L273.6,173.8 L272.5,172.3 L271.4,170.8 L270.2,169.4 L269.0,168.0 L267.8,166.6 L266.6,165.3 L265.3,164.1 L264.1,162.8 L262.8,161.6 L261.5,160.5 L260.2,159.4 L258.8,158.4 L257.5,157.4 L256.2,156.4 L254.8,155.5 L253.5,154.7 L252.2,153.8 L250.9,153.1 L249.5,152.4 L248.2,151.7 L247.0,151.1 L245.7,150.6 L244.4,150.1 L243.2,149.6 L242.0,149.2 L240.8,148.9;M157.8,204.6 L158.1,203.5 L158.3,202.5 L158.6,201.5 L158.9,200.6 L159.3,199.8 L159.7,199.0 L160.1,198.2 L160.5,197.5 L161.0,196.9 L161.5,196.4 L162.1,195.9 L162.6,195.4 L163.2,195.1 L163.8,194.8 L164.5,194.5 L165.2,194.4 L165.9,194.3 L166.6,194.2 L167.3,194.2 L168.1,194.3 L168.9,194.5 L169.7,194.7 L170.5,194.9 L171.3,195.3 L172.2,195.7 L173.1,196.1 L174.0,196.6 L174.9,197.2 L175.9,197.8 L176.9,198.5 L177.8,199.2 L178.8,200.0 L179.9,200.8 L180.9,201.7 L182.0,202.6 L183.0,203.6 L184.1,204.6 L185.2,205.6 L186.4,206.7 L187.5,207.8 L188.7,209.0 L189.8,210.1 L191.0,211.4 L192.2,212.6 L193.5,213.8 L194.7,215.1 L196.0,216.4 L197.2,217.7 L198.5,219.0 L199.8,220.3 L201.2,221.6 L202.5,222.9 L203.9,224.2 L205.2,225.6 L206.6,226.9 L208.0,228.2 L209.4,229.4 L210.9,230.7 L212.3,232.0 L213.8,233.2 L215.2,234.4 L216.7,235.6 L218.2,236.8 L219.7,237.9 L221.2,239.0 L222.7,240.0 L224.3,241.1 L225.8,242.0 L227.3,243.0 L228.9,243.9 L230.5,244.7 L232.0,245.5 L233.6,246.3 L235.2,246.9 L236.7,247.6 L238.3,248.2 L239.9,248.7 L241.5,249.2 L243.0,249.6 L244.6,249.9 L246.2,250.2 L247.7,250.5 L249.3,250.6 L250.8,250.7 L252.3,250.8 L253.8,250.8 L255.3,250.7 L256.8,250.5 L258.3,250.3 L259.7,250.0 L261.2,249.7 L262.6,249.3 L264.0,248.8 L265.3,248.2 L266.7,247.6 L268.0,247.0 L269.2,246.2 L270.5,245.4 L271.7,244.6 L272.9,243.7 L274.0,242.7 L275.1,241.7 L276.2,240.6 L277.2,239.5 L278.2,238.3 L279.1,237.1 L280.0,235.8 L280.9,234.5 L281.7,233.1 L282.4,231.7 L283.1,230.3 L283.8,228.8 L284.3,227.3 L284.9,225.7 L285.4,224.1 L285.8,222.5 L286.2,220.9 L286.5,219.2 L286.8,217.5 L287.0,215.8 L287.1,214.0 L287.2,212.3 L287.3,210.5 L287.2,208.7 L287.1,207.0 L287.0,205.2 L286.8,203.4 L286.5,201.6 L286.2,199.8 L285.8,198.0 L285.4,196.2 L284.9,194.4 L284.3,192.6 L283.7,190.9 L283.1,189.1 L282.3,187.4 L281.6,185.7 L280.8,184.0 L279.9,182.3 L279.0,180.6 L278.0,179.0 L277.0,177.4 L275.9,175.8 L274.8,174.3 L273.7,172.8 L272.5,171.3 L271.3,169.9 L270.1,168.5 L268.8,167.1 L267.5,165.8 L266.1,164.5 L264.8,163.2 L263.4,162.0 L262.0,160.9 L260.5,159.7 L259.1,158.7 L257.6,157.6 L256.2,156.7 L254.7,155.7 L253.2,154.8 L251.7,154.0 L250.3,153.2 L248.8,152.5 L247.3,151.8 L245.8,151.1 L244.4,150.5 L242.9,150.0 L241.5,149.5 L240.1,149.0 L238.7,148.6 L237.3,148.3 L236.0,148.0 L234.6,147.7;M157.0,217.0 L157.1,215.8 L157.1,214.5 L157.2,213.4 L157.3,212.2 L157.5,211.1 L157.8,210.1 L158.0,209.1 L158.3,208.1 L158.7,207.2 L159.1,206.4 L159.5,205.6 L160.0,204.9 L160.5,204.2 L161.0,203.6 L161.6,203.0 L162.2,202.6 L162.8,202.1 L163.5,201.7 L164.2,201.4 L165.0,201.2 L165.7,201.0 L166.5,200.8 L167.4,200.8 L168.2,200.8 L169.1,200.8 L170.1,200.9 L171.0,201.1 L172.0,201.3 L173.0,201.6 L174.0,201.9 L175.0,202.3 L176.1,202.8 L177.2,203.3 L178.3,203.9 L179.5,204.5 L180.6,205.1 L181.8,205.8 L183.0,206.6 L184.3,207.4 L185.5,208.2 L186.8,209.1 L188.1,210.0 L189.4,210.9 L190.7,211.9 L192.0,212.9 L193.4,213.9 L194.7,215.0 L196.1,216.1 L197.5,217.2 L199.0,218.3 L200.4,219.4 L201.8,220.6 L203.3,221.7 L204.8,222.9 L206.3,224.0 L207.8,225.2 L209.3,226.3 L210.8,227.5 L212.3,228.6 L213.9,229.8 L215.4,230.9 L217.0,232.0 L218.5,233.1 L220.1,234.1 L221.7,235.2 L223.3,236.2 L224.9,237.2 L226.5,238.1 L228.1,239.0 L229.7,239.9 L231.3,240.7 L232.9,241.5 L234.5,242.3 L236.1,243.0 L237.7,243.7 L239.4,244.3 L241.0,244.9 L242.5,245.4 L244.1,245.8 L245.7,246.2 L247.3,246.6 L248.9,246.9 L250.4,247.1 L252.0,247.3 L253.5,247.4 L255.0,247.5 L256.5,247.5 L258.0,247.4 L259.5,247.3 L260.9,247.1 L262.3,246.8 L263.7,246.5 L265.1,246.1 L266.5,245.7 L267.8,245.2 L269.1,244.6 L270.3,244.0 L271.6,243.3 L272.8,242.6 L273.9,241.7 L275.1,240.9 L276.2,240.0 L277.2,239.0 L278.2,238.0 L279.2,236.9 L280.1,235.7 L281.0,234.6 L281.9,233.3 L282.7,232.0 L283.4,230.7 L284.1,229.4 L284.8,227.9 L285.4,226.5 L285.9,225.0 L286.4,223.5 L286.9,222.0 L287.2,220.4 L287.6,218.8 L287.8,217.1 L288.1,215.5 L288.2,213.8 L288.3,212.1 L288.4,210.4 L288.4,208.7 L288.3,206.9 L288.2,205.2 L288.0,203.4 L287.7,201.6 L287.4,199.9 L287.1,198.1 L286.6,196.4 L286.1,194.6 L285.6,192.9 L285.0,191.1 L284.4,189.4 L283.7,187.7 L282.9,186.0 L282.1,184.3 L281.2,182.6 L280.3,181.0 L279.3,179.4 L278.3,177.8 L277.2,176.2 L276.1,174.7 L275.0,173.2 L273.8,171.7 L272.5,170.2 L271.2,168.8 L269.9,167.5 L268.6,166.1 L267.2,164.8 L265.8,163.6 L264.3,162.4 L262.8,161.2 L261.3,160.1 L259.8,159.0 L258.3,158.0 L256.7,157.0 L255.1,156.0 L253.6,155.1 L252.0,154.3 L250.3,153.5 L248.7,152.7 L247.1,152.0 L245.5,151.3 L243.9,150.7 L242.3,150.1 L240.7,149.6 L239.1,149.1 L237.5,148.7 L236.0,148.3 L234.4,148.0 L232.9,147.7 L231.4,147.5 L230.0,147.3 L228.5,147.2 L227.1,147.1;M158.7,230.0 L158.4,228.6 L158.2,227.3 L158.1,226.0 L157.9,224.7 L157.9,223.4 L157.9,222.2 L157.9,221.0 L158.0,219.9 L158.2,218.8 L158.4,217.7 L158.6,216.7 L158.9,215.7 L159.2,214.7 L159.6,213.9 L160.0,213.0 L160.5,212.2 L161.0,211.5 L161.6,210.8 L162.2,210.2 L162.8,209.6 L163.5,209.1 L164.2,208.7 L165.0,208.3 L165.8,207.9 L166.6,207.7 L167.5,207.4 L168.4,207.3 L169.4,207.1 L170.4,207.1 L171.4,207.1 L172.4,207.1 L173.5,207.3 L174.6,207.4 L175.8,207.6 L176.9,207.9 L178.1,208.2 L179.4,208.6 L180.6,209.0 L181.9,209.5 L183.2,210.0 L184.5,210.6 L185.9,211.2 L187.3,211.8 L188.7,212.5 L190.1,213.2 L191.5,214.0 L193.0,214.8 L194.5,215.6 L195.9,216.4 L197.5,217.3 L199.0,218.2 L200.5,219.1 L202.1,220.0 L203.6,221.0 L205.2,221.9 L206.8,222.9 L208.4,223.9 L210.0,224.9 L211.7,225.8 L213.3,226.8 L214.9,227.8 L216.6,228.8 L218.2,229.7 L219.9,230.7 L221.6,231.6 L223.2,232.5 L224.9,233.4 L226.6,234.3 L228.2,235.2 L229.9,236.0 L231.6,236.8 L233.3,237.5 L234.9,238.3 L236.6,239.0 L238.3,239.6 L239.9,240.2 L241.5,240.8 L243.2,241.3 L244.8,241.8 L246.4,242.3 L248.0,242.6 L249.6,243.0 L251.2,243.3 L252.8,243.5 L254.3,243.7 L255.9,243.8 L257.4,243.8 L258.9,243.8 L260.3,243.8 L261.8,243.7 L263.2,243.5 L264.6,243.3 L266.0,243.0 L267.4,242.6 L268.7,242.2 L270.0,241.8 L271.2,241.2 L272.5,240.6 L273.7,240.0 L274.8,239.3 L275.9,238.5 L277.0,237.7 L278.1,236.8 L279.1,235.9 L280.1,234.9 L281.0,233.9 L281.9,232.8 L282.7,231.7 L283.5,230.5 L284.2,229.2 L284.9,228.0 L285.6,226.7 L286.2,225.3 L286.7,223.9 L287.2,222.5 L287.7,221.0 L288.1,219.5 L288.4,218.0 L288.7,216.4 L288.9,214.8 L289.1,213.2 L289.2,211.6 L289.2,209.9 L289.2,208.2 L289.2,206.6 L289.1,204.9 L288.9,203.2 L288.7,201.4 L288.4,199.7 L288.0,198.0 L287.6,196.3 L287.2,194.6 L286.6,192.8 L286.1,191.1 L285.4,189.4 L284.7,187.7 L284.0,186.1 L283.2,184.4 L282.3,182.8 L281.4,181.1 L280.5,179.5 L279.5,178.0 L278.4,176.4 L277.3,174.9 L276.1,173.4 L274.9,171.9 L273.7,170.5 L272.4,169.1 L271.1,167.7 L269.7,166.4 L268.3,165.1 L266.9,163.8 L265.4,162.6 L263.9,161.5 L262.3,160.3 L260.8,159.2 L259.2,158.2 L257.6,157.2 L255.9,156.3 L254.3,155.4 L252.6,154.5 L250.9,153.7 L249.2,152.9 L247.5,152.2 L245.8,151.5 L244.1,150.9 L242.4,150.4 L240.6,149.8 L238.9,149.4 L237.2,148.9 L235.5,148.6 L233.8,148.2 L232.2,147.9 L230.5,147.7 L228.9,147.5 L227.2,147.3 L225.6,147.2 L224.1,147.2 L222.5,147.2 L221.0,147.2 L219.6,147.3;M163.0,242.9 L162.4,241.5 L161.9,240.1 L161.5,238.8 L161.1,237.4 L160.7,236.1 L160.4,234.7 L160.2,233.5 L160.0,232.2 L159.9,230.9 L159.8,229.7 L159.8,228.5 L159.8,227.4 L159.9,226.2 L160.1,225.1 L160.3,224.1 L160.6,223.1 L160.9,222.1 L161.2,221.2 L161.7,220.3 L162.1,219.5 L162.6,218.7 L163.2,217.9 L163.8,217.3 L164.5,216.6 L165.2,216.0 L166.0,215.5 L166.8,215.0 L167.6,214.6 L168.5,214.2 L169.5,213.8 L170.4,213.6 L171.5,213.3 L172.5,213.2 L173.6,213.0 L174.8,213.0 L175.9,213.0 L177.1,213.0 L178.4,213.1 L179.7,213.2 L181.0,213.4 L182.3,213.6 L183.7,213.9 L185.1,214.2 L186.5,214.6 L187.9,215.0 L189.4,215.4 L190.9,215.9 L192.4,216.4 L194.0,217.0 L195.6,217.6 L197.1,218.2 L198.7,218.8 L200.4,219.5 L202.0,220.2 L203.7,220.9 L205.3,221.6 L207.0,222.4 L208.7,223.1 L210.4,223.9 L212.1,224.7 L213.8,225.5 L215.6,226.2 L217.3,227.0 L219.0,227.8 L220.8,228.6 L222.5,229.4 L224.3,230.2 L226.0,230.9 L227.8,231.7 L229.5,232.4 L231.3,233.1 L233.0,233.8 L234.7,234.4 L236.5,235.1 L238.2,235.7 L239.9,236.2 L241.6,236.8 L243.3,237.3 L245.0,237.7 L246.6,238.2 L248.3,238.6 L249.9,238.9 L251.5,239.2 L253.1,239.4 L254.7,239.6 L256.3,239.8 L257.8,239.9 L259.4,240.0 L260.9,240.0 L262.3,239.9 L263.8,239.8 L265.2,239.6 L266.6,239.4 L268.0,239.2 L269.3,238.8 L270.6,238.4 L271.9,238.0 L273.1,237.5 L274.3,237.0 L275.4,236.3 L276.6,235.7 L277.7,235.0 L278.7,234.2 L279.7,233.4 L280.7,232.5 L281.6,231.5 L282.5,230.6 L283.3,229.5 L284.1,228.4 L284.8,227.3 L285.5,226.1 L286.2,224.9 L286.8,223.7 L287.3,222.3 L287.8,221.0 L288.2,219.6 L288.6,218.2 L289.0,216.8 L289.3,215.3 L289.5,213.8 L289.7,212.2 L289.8,210.7 L289.8,209.1 L289.8,207.5 L289.8,205.9 L289.7,204.3 L289.5,202.6 L289.3,201.0 L289.0,199.3 L288.7,197.6 L288.3,195.9 L287.9,194.3 L287.4,192.6 L286.8,190.9 L286.2,189.3 L285.5,187.6 L284.8,186.0 L284.0,184.3 L283.2,182.7 L282.3,181.1 L281.4,179.5 L280.4,178.0 L279.3,176.4 L278.2,174.9 L277.1,173.4 L275.9,172.0 L274.7,170.5 L273.4,169.2 L272.1,167.8 L270.7,166.5 L269.3,165.2 L267.9,163.9 L266.4,162.7 L264.9,161.6 L263.3,160.5 L261.8,159.4 L260.1,158.3 L258.5,157.3 L256.8,156.4 L255.2,155.5 L253.5,154.6 L251.7,153.8 L250.0,153.1 L248.2,152.4 L246.5,151.7 L244.7,151.1 L242.9,150.5 L241.1,150.0 L239.3,149.6 L237.5,149.1 L235.7,148.8 L233.9,148.4 L232.1,148.2 L230.3,147.9 L228.6,147.8 L226.8,147.6 L225.1,147.5 L223.4,147.5 L221.7,147.5 L220.0,147.5 L218.4,147.6 L216.7,147.7 L215.2,147.9 L213.6,148.1 L212.1,148.3 L210.6,148.6;M170.0,255.0 L169.1,253.7 L168.3,252.4 L167.5,251.0 L166.8,249.7 L166.1,248.4 L165.5,247.1 L165.0,245.8 L164.5,244.5 L164.1,243.2 L163.7,241.9 L163.4,240.6 L163.2,239.4 L163.0,238.1 L162.8,236.9 L162.8,235.8 L162.8,234.6 L162.8,233.5 L162.9,232.4 L163.1,231.3 L163.3,230.2 L163.6,229.2 L164.0,228.3 L164.4,227.3 L164.8,226.5 L165.3,225.6 L165.9,224.8 L166.5,224.0 L167.2,223.3 L168.0,222.6 L168.7,222.0 L169.6,221.4 L170.5,220.9 L171.4,220.4 L172.4,220.0 L173.4,219.6 L174.5,219.2 L175.6,218.9 L176.7,218.7 L177.9,218.5 L179.2,218.3 L180.5,218.2 L181.8,218.2 L183.1,218.2 L184.5,218.2 L186.0,218.3 L187.4,218.4 L188.9,218.5 L190.4,218.7 L192.0,219.0 L193.6,219.2 L195.2,219.5 L196.8,219.9 L198.4,220.2 L200.1,220.6 L201.8,221.1 L203.5,221.5 L205.2,222.0 L206.9,222.5 L208.7,223.0 L210.5,223.6 L212.2,224.1 L214.0,224.7 L215.8,225.2 L217.6,225.8 L219.4,226.4 L221.2,227.0 L223.1,227.6 L224.9,228.2 L226.7,228.8 L228.5,229.3 L230.3,229.9 L232.1,230.4 L233.9,231.0 L235.7,231.5 L237.5,232.0 L239.3,232.5 L241.0,233.0 L242.8,233.4 L244.5,233.8 L246.3,234.2 L248.0,234.5 L249.7,234.8 L251.3,235.1 L253.0,235.4 L254.6,235.5 L256.2,235.7 L257.8,235.8 L259.4,235.9 L260.9,235.9 L262.4,235.9 L263.9,235.8 L265.4,235.7 L266.8,235.6 L268.2,235.3 L269.5,235.1 L270.8,234.8 L272.1,234.4 L273.4,234.0 L274.6,233.5 L275.8,233.0 L276.9,232.4 L278.0,231.8 L279.0,231.1 L280.1,230.4 L281.0,229.6 L281.9,228.7 L282.8,227.9 L283.7,226.9 L284.4,225.9 L285.2,224.9 L285.9,223.8 L286.5,222.7 L287.1,221.6 L287.7,220.4 L288.2,219.1 L288.6,217.8 L289.0,216.5 L289.3,215.2 L289.6,213.8 L289.8,212.4 L290.0,210.9 L290.1,209.4 L290.2,207.9 L290.2,206.4 L290.2,204.9 L290.1,203.3 L289.9,201.7 L289.7,200.2 L289.4,198.6 L289.1,196.9 L288.7,195.3 L288.3,193.7 L287.8,192.1 L287.3,190.5 L286.7,188.8 L286.0,187.2 L285.3,185.6 L284.5,184.0 L283.7,182.4 L282.9,180.9 L281.9,179.3 L281.0,177.8 L279.9,176.3 L278.9,174.8 L277.8,173.3 L276.6,171.9 L275.4,170.5 L274.1,169.1 L272.8,167.8 L271.5,166.4 L270.1,165.2 L268.7,163.9 L267.2,162.7 L265.7,161.6 L264.2,160.5 L262.6,159.4 L261.0,158.3 L259.4,157.4 L257.7,156.4 L256.0,155.5 L254.3,154.7 L252.6,153.9 L250.8,153.1 L249.0,152.4 L247.2,151.8 L245.4,151.2 L243.6,150.6 L241.8,150.1 L239.9,149.7 L238.1,149.2 L236.2,148.9 L234.4,148.6 L232.5,148.3 L230.7,148.1 L228.8,147.9 L227.0,147.8 L225.2,147.8 L223.4,147.7 L221.6,147.7 L219.8,147.8 L218.0,147.9 L216.3,148.1 L214.5,148.3 L212.8,148.5 L211.2,148.7 L209.5,149.0 L207.9,149.4 L206.4,149.8 L204.8,150.2 L203.3,150.6 L201.9,151.1 L200.5,151.6;M179.5,265.5 L178.4,264.4 L177.2,263.3 L176.2,262.1 L175.1,260.9 L174.2,259.7 L173.3,258.5 L172.4,257.3 L171.6,256.1 L170.9,254.8 L170.2,253.6 L169.6,252.3 L169.0,251.1 L168.5,249.8 L168.1,248.6 L167.7,247.4 L167.4,246.2 L167.1,245.0 L166.9,243.8 L166.8,242.6 L166.8,241.4 L166.8,240.3 L166.8,239.2 L167.0,238.1 L167.2,237.0 L167.4,236.0 L167.7,235.0 L168.1,234.0 L168.6,233.1 L169.1,232.2 L169.6,231.3 L170.3,230.5 L170.9,229.7 L171.7,228.9 L172.5,228.2 L173.3,227.5 L174.2,226.9 L175.2,226.3 L176.2,225.7 L177.2,225.2 L178.3,224.8 L179.5,224.3 L180.7,224.0 L181.9,223.6 L183.2,223.3 L184.6,223.1 L185.9,222.8 L187.4,222.7 L188.8,222.5 L190.3,222.4 L191.8,222.4 L193.4,222.4 L195.0,222.4 L196.6,222.4 L198.2,222.5 L199.9,222.7 L201.6,222.8 L203.3,223.0 L205.1,223.2 L206.8,223.4 L208.6,223.7 L210.4,224.0 L212.2,224.2 L214.0,224.6 L215.9,224.9 L217.7,225.2 L219.6,225.6 L221.4,226.0 L223.3,226.3 L225.1,226.7 L227.0,227.1 L228.9,227.5 L230.7,227.9 L232.6,228.2 L234.4,228.6 L236.3,229.0 L238.1,229.3 L239.9,229.6 L241.7,230.0 L243.5,230.3 L245.3,230.5 L247.1,230.8 L248.8,231.0 L250.6,231.2 L252.3,231.4 L254.0,231.6 L255.6,231.7 L257.3,231.8 L258.9,231.8 L260.5,231.9 L262.0,231.8 L263.5,231.8 L265.0,231.7 L266.5,231.5 L267.9,231.3 L269.3,231.1 L270.7,230.8 L272.0,230.5 L273.3,230.2 L274.5,229.7 L275.7,229.3 L276.9,228.8 L278.0,228.2 L279.0,227.6 L280.1,227.0 L281.1,226.3 L282.0,225.5 L282.9,224.7 L283.7,223.9 L284.5,223.0 L285.3,222.1 L286.0,221.1 L286.6,220.1 L287.2,219.0 L287.8,217.9 L288.3,216.8 L288.7,215.6 L289.1,214.4 L289.4,213.1 L289.7,211.9 L289.9,210.5 L290.1,209.2 L290.2,207.8 L290.3,206.4 L290.3,205.0 L290.3,203.5 L290.2,202.0 L290.0,200.6 L289.8,199.0 L289.5,197.5 L289.2,196.0 L288.9,194.4 L288.4,192.9 L287.9,191.3 L287.4,189.8 L286.8,188.2 L286.2,186.6 L285.5,185.1 L284.7,183.5 L283.9,182.0 L283.1,180.5 L282.2,179.0 L281.2,177.5 L280.2,176.0 L279.2,174.5 L278.1,173.1 L277.0,171.7 L275.8,170.3 L274.5,168.9 L273.3,167.6 L271.9,166.3 L270.6,165.0 L269.2,163.8 L267.7,162.6 L266.3,161.5 L264.8,160.4 L263.2,159.3 L261.6,158.3 L260.0,157.3 L258.4,156.3 L256.7,155.4 L255.0,154.6 L253.3,153.8 L251.5,153.1 L249.8,152.4 L248.0,151.7 L246.2,151.1 L244.3,150.6 L242.5,150.1 L240.7,149.6 L238.8,149.2 L236.9,148.9 L235.0,148.6 L233.2,148.3 L231.3,148.1 L229.4,148.0 L227.5,147.9 L225.6,147.9 L223.8,147.9 L221.9,147.9 L220.1,148.0 L218.2,148.1 L216.4,148.3 L214.6,148.5 L212.8,148.8 L211.0,149.1 L209.3,149.5 L207.6,149.8 L205.9,150.3 L204.2,150.7 L202.6,151.2 L201.0,151.7 L199.5,152.3 L197.9,152.9 L196.5,153.5 L195.0,154.1 L193.6,154.8 L192.3,155.4 L191.0,156.1;M189.7,273.1 L188.4,272.2 L187.0,271.3 L185.7,270.3 L184.5,269.4 L183.3,268.3 L182.2,267.3 L181.1,266.2 L180.1,265.2 L179.1,264.1 L178.2,262.9 L177.3,261.8 L176.5,260.6 L175.8,259.5 L175.1,258.3 L174.4,257.1 L173.9,255.9 L173.4,254.8 L173.0,253.6 L172.6,252.4 L172.3,251.2 L172.0,250.1 L171.9,248.9 L171.8,247.8 L171.7,246.6 L171.7,245.5 L171.8,244.4 L172.0,243.3 L172.2,242.3 L172.5,241.2 L172.9,240.2 L173.3,239.2 L173.8,238.3 L174.3,237.3 L174.9,236.4 L175.6,235.5 L176.3,234.7 L177.1,233.9 L177.9,233.1 L178.8,232.4 L179.8,231.7 L180.8,231.0 L181.9,230.4 L183.0,229.8 L184.2,229.2 L185.4,228.7 L186.7,228.2 L188.0,227.8 L189.4,227.4 L190.8,227.0 L192.2,226.7 L193.7,226.4 L195.2,226.1 L196.8,225.9 L198.4,225.7 L200.0,225.5 L201.7,225.4 L203.4,225.3 L205.1,225.2 L206.8,225.2 L208.6,225.1 L210.4,225.2 L212.2,225.2 L214.0,225.2 L215.8,225.3 L217.7,225.4 L219.5,225.5 L221.4,225.6 L223.3,225.8 L225.2,225.9 L227.1,226.0 L228.9,226.2 L230.8,226.4 L232.7,226.5 L234.6,226.7 L236.5,226.9 L238.3,227.0 L240.2,227.2 L242.0,227.3 L243.9,227.5 L245.7,227.6 L247.5,227.7 L249.3,227.8 L251.0,227.9 L252.8,228.0 L254.5,228.0 L256.2,228.0 L257.8,228.0 L259.5,228.0 L261.1,227.9 L262.6,227.8 L264.2,227.7 L265.7,227.5 L267.2,227.3 L268.6,227.1 L270.0,226.8 L271.3,226.5 L272.7,226.2 L273.9,225.8 L275.2,225.4 L276.4,224.9 L277.5,224.4 L278.6,223.9 L279.7,223.3 L280.7,222.7 L281.7,222.0 L282.6,221.3 L283.4,220.5 L284.2,219.7 L285.0,218.9 L285.7,218.0 L286.4,217.1 L287.0,216.1 L287.6,215.1 L288.1,214.1 L288.5,213.0 L288.9,211.9 L289.2,210.7 L289.5,209.5 L289.8,208.3 L289.9,207.1 L290.1,205.8 L290.1,204.5 L290.2,203.2 L290.1,201.8 L290.0,200.4 L289.9,199.0 L289.7,197.6 L289.4,196.2 L289.1,194.7 L288.7,193.2 L288.3,191.8 L287.8,190.3 L287.3,188.8 L286.7,187.3 L286.1,185.8 L285.4,184.3 L284.6,182.8 L283.9,181.4 L283.0,179.9 L282.1,178.4 L281.2,177.0 L280.2,175.5 L279.2,174.1 L278.1,172.7 L277.0,171.3 L275.8,170.0 L274.6,168.6 L273.4,167.3 L272.1,166.0 L270.7,164.8 L269.3,163.6 L267.9,162.4 L266.5,161.3 L265.0,160.2 L263.5,159.1 L261.9,158.1 L260.3,157.1 L258.7,156.2 L257.1,155.3 L255.4,154.4 L253.7,153.7 L252.0,152.9 L250.3,152.2 L248.5,151.6 L246.7,151.0 L244.9,150.4 L243.1,149.9 L241.2,149.5 L239.4,149.1 L237.5,148.8 L235.7,148.5 L233.8,148.2 L231.9,148.0 L230.0,147.9 L228.1,147.8 L226.3,147.8 L224.4,147.8 L222.5,147.9 L220.6,148.0 L218.8,148.2 L216.9,148.4 L215.0,148.6 L213.2,148.9 L211.4,149.3 L209.6,149.7 L207.8,150.1 L206.1,150.6 L204.3,151.1 L202.6,151.6 L200.9,152.2 L199.3,152.8 L197.6,153.4 L196.1,154.1 L194.5,154.8 L193.0,155.5 L191.5,156.3 L190.1,157.1 L188.6,157.9 L187.3,158.7 L186.0,159.5 L184.7,160.4 L183.5,161.2 L182.3,162.1 L181.2,163.0;M199.6,278.1 L198.1,277.4 L196.7,276.7 L195.3,276.0 L194.0,275.2 L192.6,274.4 L191.4,273.6 L190.1,272.7 L188.9,271.8 L187.8,270.8 L186.7,269.9 L185.7,268.9 L184.7,267.9 L183.8,266.8 L183.0,265.8 L182.2,264.7 L181.4,263.6 L180.8,262.5 L180.1,261.4 L179.6,260.3 L179.1,259.1 L178.7,258.0 L178.3,256.9 L178.0,255.7 L177.8,254.6 L177.7,253.5 L177.6,252.3 L177.6,251.2 L177.6,250.1 L177.7,249.0 L177.9,247.9 L178.2,246.9 L178.5,245.8 L178.9,244.8 L179.3,243.8 L179.8,242.8 L180.4,241.8 L181.1,240.8 L181.8,239.9 L182.5,239.0 L183.4,238.2 L184.3,237.3 L185.2,236.5 L186.2,235.7 L187.3,235.0 L188.4,234.3 L189.6,233.6 L190.8,232.9 L192.1,232.3 L193.4,231.7 L194.7,231.1 L196.2,230.6 L197.6,230.1 L199.1,229.6 L200.7,229.2 L202.2,228.8 L203.8,228.4 L205.5,228.0 L207.2,227.7 L208.9,227.4 L210.6,227.2 L212.3,226.9 L214.1,226.7 L215.9,226.5 L217.7,226.3 L219.6,226.2 L221.4,226.0 L223.3,225.9 L225.1,225.8 L227.0,225.7 L228.9,225.6 L230.8,225.6 L232.7,225.5 L234.5,225.4 L236.4,225.4 L238.3,225.3 L240.2,225.3 L242.0,225.3 L243.9,225.2 L245.7,225.2 L247.5,225.1 L249.3,225.0 L251.1,225.0 L252.8,224.9 L254.6,224.8 L256.3,224.7 L257.9,224.5 L259.6,224.4 L261.2,224.2 L262.8,224.0 L264.4,223.8 L265.9,223.5 L267.4,223.3 L268.8,223.0 L270.2,222.7 L271.6,222.3 L272.9,221.9 L274.2,221.5 L275.4,221.1 L276.6,220.6 L277.7,220.0 L278.8,219.5 L279.9,218.9 L280.9,218.3 L281.8,217.6 L282.7,216.9 L283.6,216.2 L284.4,215.4 L285.1,214.6 L285.8,213.8 L286.4,212.9 L287.0,212.0 L287.5,211.0 L288.0,210.0 L288.4,209.0 L288.8,207.9 L289.1,206.9 L289.3,205.7 L289.5,204.6 L289.6,203.4 L289.7,202.2 L289.7,201.0 L289.7,199.7 L289.6,198.4 L289.5,197.1 L289.3,195.8 L289.0,194.5 L288.7,193.1 L288.3,191.7 L287.9,190.4 L287.4,189.0 L286.9,187.6 L286.3,186.1 L285.7,184.7 L285.0,183.3 L284.3,181.9 L283.5,180.5 L282.7,179.1 L281.8,177.7 L280.9,176.3 L279.9,174.9 M260.3,156.9 L258.7,156.0 L257.1,155.1 L255.5,154.3 L253.8,153.5 L252.1,152.7 L250.4,152.0 L248.7,151.4 L246.9,150.8 L245.2,150.2 L243.4,149.7 L241.6,149.3 L239.8,148.9 L237.9,148.6 L236.1,148.3 L234.2,148.0 L232.4,147.9 L230.5,147.7 L228.7,147.7 L226.8,147.6 L224.9,147.7 L223.1,147.7 L221.2,147.9 L219.3,148.1 L217.5,148.3 L215.6,148.6 L213.8,148.9 L212.0,149.3 L210.2,149.7 L208.4,150.2 L206.6,150.7 L204.8,151.2 L203.1,151.8 L201.3,152.4 L199.6,153.1 L198.0,153.8 L196.3,154.5 L194.7,155.3 L193.1,156.1 L191.5,156.9 L190.0,157.7 L188.5,158.6 L187.0,159.5 L185.6,160.4 L184.2,161.4 L182.9,162.3 L181.6,163.3 L180.4,164.3 L179.1,165.3 L178.0,166.3 L176.9,167.3 L175.8,168.3 L174.8,169.3 L173.8,170.3 L172.9,171.3;M208.6,281.0 L207.1,280.5 L205.6,280.0 L204.2,279.5 L202.8,278.9 L201.4,278.3 L200.1,277.7 L198.8,277.0 L197.5,276.2 L196.3,275.5 L195.2,274.7 L194.1,273.8 L193.0,272.9 L192.0,272.0 L191.1,271.1 L190.2,270.1 L189.3,269.2 L188.5,268.2 L187.8,267.1 L187.2,266.1 L186.6,265.0 L186.0,264.0 L185.6,262.9 L185.2,261.8 L184.8,260.7 L184.6,259.6 L184.4,258.5 L184.2,257.3 L184.2,256.2 L184.2,255.1 L184.3,254.0 L184.4,252.9 L184.6,251.8 L184.9,250.7 L185.2,249.6 L185.7,248.6 L186.1,247.5 L186.7,246.5 L187.3,245.5 L188.0,244.5 L188.7,243.5 L189.5,242.5 L190.4,241.6 L191.3,240.7 L192.3,239.8 L193.3,238.9 L194.4,238.1 L195.6,237.2 L196.8,236.5 L198.0,235.7 L199.3,234.9 L200.7,234.2 L202.1,233.5 L203.5,232.9 L205.0,232.2 L206.5,231.6 L208.1,231.0 L209.7,230.5 L211.3,229.9 L212.9,229.4 L214.6,228.9 L216.3,228.5 L218.1,228.0 L219.8,227.6 L221.6,227.2 L223.4,226.8 L225.2,226.5 L227.1,226.1 L228.9,225.8 L230.7,225.5 L232.6,225.2 L234.4,224.9 L236.3,224.6 L238.1,224.3 L240.0,224.1 L241.8,223.8 L243.6,223.5 L245.5,223.3 L247.3,223.0 L249.1,222.8 L250.8,222.5 L252.6,222.3 L254.3,222.0 L256.0,221.7 L257.7,221.4 L259.4,221.1 L261.0,220.8 L262.6,220.5 L264.1,220.2 L265.7,219.8 L267.1,219.5 L268.6,219.1 L270.0,218.7 L271.4,218.2 L272.7,217.8 L274.0,217.3 L275.2,216.8 L276.4,216.3 L277.5,215.7 L278.6,215.1 L279.7,214.5 L280.6,213.9 L281.6,213.2 L282.5,212.5 L283.3,211.8 L284.1,211.0 L284.8,210.2 L285.5,209.4 L286.1,208.6 L286.6,207.7 L287.1,206.8 L287.6,205.8 L287.9,204.9 L288.3,203.9 L288.5,202.8 L288.7,201.8 L288.9,200.7 L289.0,199.6 L289.0,198.4 L289.0,197.3 L288.9,196.1 L288.8,194.9 L288.6,193.7 L288.4,192.4 L288.1,191.2 L287.7,189.9 L287.3,188.6 L286.8,187.3 L286.3,186.0 L285.7,184.7 L285.1,183.4 L284.4,182.0 L283.7,180.7 L282.9,179.4 M245.1,150.0 L243.3,149.5 L241.5,149.1 L239.8,148.7 L238.0,148.4 L236.2,148.1 L234.4,147.8 L232.6,147.6 L230.7,147.5 L228.9,147.4 L227.1,147.4 L225.2,147.4 L223.4,147.5 L221.6,147.6 L219.8,147.8 L217.9,148.1 L216.1,148.4 L214.3,148.7 L212.5,149.1 L210.7,149.5 L208.9,150.0 L207.2,150.5 L205.4,151.1 L203.7,151.7 L201.9,152.4 L200.2,153.1 L198.6,153.9 L196.9,154.6 L195.3,155.5 L193.6,156.3 L192.1,157.2 L190.5,158.1 L189.0,159.0 L187.5,160.0 L186.0,161.0 L184.5,162.0 L183.1,163.1 L181.8,164.1 L180.4,165.2 L179.1,166.3 L177.9,167.4 L176.7,168.5 L175.5,169.6 L174.4,170.7 L173.3,171.9 L172.2,173.0 L171.2,174.1 L170.3,175.3 L169.4,176.4 L168.5,177.5 L167.7,178.6 L167.0,179.7 L166.3,180.8;M217.8,282.6 L216.3,282.4 L214.9,282.1 L213.4,281.8 L212.0,281.4 L210.6,281.0 L209.3,280.6 L207.9,280.0 L206.6,279.5 L205.4,278.9 L204.2,278.3 L203.0,277.6 L201.9,276.9 L200.8,276.1 L199.8,275.3 L198.9,274.5 L197.9,273.7 L197.1,272.8 L196.3,271.9 L195.5,270.9 L194.8,269.9 L194.2,269.0 L193.7,268.0 L193.1,266.9 L192.7,265.9 L192.3,264.8 L192.0,263.7 L191.8,262.6 L191.6,261.6 L191.5,260.4 L191.5,259.3 L191.5,258.2 L191.6,257.1 L191.8,256.0 L192.0,254.9 L192.3,253.8 L192.7,252.7 L193.1,251.6 L193.6,250.5 L194.2,249.4 L194.8,248.3 L195.5,247.2 L196.2,246.2 L197.1,245.2 L197.9,244.1 L198.9,243.1 L199.9,242.1 L200.9,241.2 L202.0,240.2 L203.2,239.3 L204.4,238.4 L205.7,237.5 L207.0,236.6 L208.3,235.8 L209.7,235.0 L211.2,234.1 L212.7,233.4 L214.2,232.6 L215.7,231.9 L217.3,231.1 L218.9,230.4 L220.6,229.8 L222.3,229.1 L223.9,228.5 L225.7,227.9 L227.4,227.3 L229.1,226.7 L230.9,226.1 L232.7,225.6 L234.5,225.0 L236.2,224.5 L238.0,224.0 L239.8,223.5 L241.6,223.0 L243.4,222.5 L245.2,222.1 L246.9,221.6 L248.7,221.1 L250.4,220.7 L252.1,220.2 L253.9,219.8 L255.5,219.3 L257.2,218.9 L258.8,218.4 L260.4,217.9 L262.0,217.5 L263.6,217.0 L265.1,216.5 L266.6,216.0 L268.0,215.5 L269.4,215.0 L270.8,214.5 L272.1,213.9 L273.3,213.4 L274.6,212.8 L275.8,212.2 L276.9,211.6 L278.0,211.0 L279.0,210.3 L280.0,209.6 L280.9,208.9 L281.8,208.2 L282.6,207.5 L283.4,206.7 L284.1,205.9 L284.7,205.1 L285.3,204.3 L285.8,203.4 L286.3,202.5 L286.7,201.6 L287.1,200.7 L287.4,199.7 L287.6,198.7 L287.8,197.7 L287.9,196.7 L288.0,195.7 L288.0,194.6 L287.9,193.5 L287.8,192.4 L287.6,191.3 L287.4,190.1 L287.1,189.0 L286.8,187.8 L286.4,186.6 L285.9,185.4 L285.4,184.2 L284.8,183.0 L284.2,181.7 L283.6,180.5 M234.1,147.6 L232.3,147.4 L230.6,147.3 L228.8,147.2 L227.0,147.2 L225.2,147.2 L223.4,147.3 L221.7,147.4 L219.9,147.6 L218.1,147.8 L216.3,148.1 L214.6,148.4 L212.8,148.8 L211.1,149.3 L209.3,149.8 L207.6,150.3 L205.9,150.9 L204.2,151.5 L202.5,152.2 L200.8,152.9 L199.2,153.7 L197.5,154.5 L195.9,155.4 L194.3,156.3 L192.8,157.2 L191.2,158.1 L189.7,159.1 L188.2,160.2 L186.7,161.2 L185.3,162.3 L183.8,163.4 L182.5,164.6 L181.1,165.7 L179.8,166.9 L178.5,168.1 L177.2,169.3 L176.0,170.5 L174.8,171.7 L173.7,173.0 L172.5,174.2 L171.5,175.5 L170.4,176.7 L169.4,178.0 L168.5,179.2 L167.6,180.4 L166.7,181.7 L165.9,182.9 L165.1,184.1 L164.4,185.3 L163.7,186.5 L163.1,187.7 L162.5,188.8 L161.9,189.9 L161.4,191.1 L161.0,192.1;M225.6,283.0 L224.2,282.9 L222.8,282.8 L221.4,282.7 L220.0,282.4 L218.7,282.2 L217.4,281.9 L216.1,281.5 L214.8,281.1 L213.6,280.7 L212.4,280.2 L211.3,279.6 L210.2,279.0 L209.1,278.4 L208.1,277.7 L207.1,277.0 L206.2,276.3 L205.3,275.5 L204.5,274.7 L203.7,273.8 L203.0,272.9 L202.4,272.0 L201.8,271.0 L201.3,270.1 L200.8,269.1 L200.4,268.1 L200.0,267.0 L199.8,266.0 L199.6,264.9 L199.4,263.8 L199.3,262.7 L199.3,261.6 L199.4,260.5 L199.5,259.3 L199.7,258.2 L199.9,257.0 L200.2,255.9 L200.6,254.7 L201.1,253.6 L201.6,252.5 L202.1,251.3 L202.8,250.2 L203.5,249.0 L204.3,247.9 L205.1,246.8 L206.0,245.7 L206.9,244.6 L207.9,243.5 L208.9,242.4 L210.0,241.4 L211.2,240.3 L212.4,239.3 L213.6,238.3 L214.9,237.3 L216.3,236.3 L217.6,235.3 L219.0,234.4 L220.5,233.5 L222.0,232.6 L223.5,231.7 L225.0,230.8 L226.6,229.9 L228.2,229.1 L229.8,228.3 L231.5,227.5 L233.1,226.7 L234.8,225.9 L236.5,225.1 L238.2,224.4 L239.9,223.6 L241.6,222.9 L243.3,222.2 L244.9,221.5 L246.6,220.8 L248.3,220.2 L250.0,219.5 L251.7,218.8 L253.3,218.2 L254.9,217.5 L256.6,216.9 L258.2,216.3 L259.7,215.6 L261.3,215.0 L262.8,214.3 L264.3,213.7 L265.7,213.1 L267.1,212.4 L268.5,211.8 L269.8,211.1 L271.1,210.5 L272.4,209.8 L273.6,209.1 L274.8,208.4 L275.9,207.7 L276.9,207.0 L278.0,206.3 L278.9,205.6 L279.8,204.8 L280.7,204.1 L281.5,203.3 L282.2,202.5 L282.9,201.7 L283.6,200.9 L284.1,200.0 L284.7,199.2 L285.1,198.3 L285.5,197.4 L285.8,196.5 L286.1,195.6 L286.3,194.6 L286.5,193.7 L286.6,192.7 L286.6,191.7 L286.6,190.7 L286.5,189.6 L286.4,188.6 L286.2,187.5 L285.9,186.5 L285.6,185.4 L285.2,184.3 L284.7,183.2 L284.3,182.1 L283.7,180.9 L283.1,179.8 L282.4,178.7 M226.5,147.0 L224.8,147.0 L223.1,147.1 L221.3,147.2 L219.6,147.4 L217.9,147.6 L216.2,147.9 L214.5,148.2 L212.8,148.6 L211.1,149.0 L209.4,149.5 L207.7,150.0 L206.1,150.6 L204.4,151.2 L202.8,151.9 L201.2,152.6 L199.6,153.4 L198.0,154.2 L196.4,155.1 L194.9,156.0 L193.4,157.0 L191.9,158.0 L190.4,159.0 L188.9,160.0 L187.5,161.1 L186.1,162.3 L184.7,163.4 L183.4,164.6 L182.0,165.8 L180.7,167.1 L179.4,168.3 L178.2,169.6 L177.0,170.9 L175.8,172.2 L174.6,173.6 L173.5,174.9 L172.4,176.3 L171.4,177.6 L170.3,179.0 L169.3,180.3 L168.4,181.7 L167.5,183.1 L166.6,184.4 L165.7,185.8 L164.9,187.1 L164.1,188.4 L163.4,189.7 L162.7,191.0 L162.1,192.3 L161.5,193.6 L160.9,194.8 L160.4,196.0 L159.9,197.2 L159.5,198.4 L159.1,199.5 L158.7,200.6 L158.4,201.7 L158.2,202.7;M233.4,282.5 L232.1,282.6 L230.8,282.6 L229.5,282.6 L228.2,282.6 L226.9,282.4 L225.6,282.3 L224.4,282.1 L223.2,281.8 L222.0,281.5 L220.9,281.1 L219.7,280.7 L218.7,280.2 L217.6,279.7 L216.6,279.2 L215.7,278.6 L214.8,277.9 L213.9,277.2 L213.1,276.5 L212.3,275.7 L211.6,274.9 L210.9,274.1 L210.3,273.2 L209.8,272.3 L209.3,271.3 L208.9,270.4 L208.5,269.4 L208.2,268.4 L207.9,267.3 L207.7,266.2 L207.6,265.1 L207.6,264.0 L207.6,262.9 L207.6,261.8 L207.8,260.6 L208.0,259.4 L208.2,258.3 L208.5,257.1 L208.9,255.9 L209.4,254.7 L209.9,253.5 L210.5,252.3 L211.1,251.0 L211.8,249.8 L212.5,248.6 L213.3,247.4 L214.2,246.2 L215.1,245.0 L216.1,243.9 L217.1,242.7 L218.2,241.5 L219.3,240.3 L220.5,239.2 L221.7,238.1 L222.9,236.9 L224.2,235.8 L225.5,234.7 L226.9,233.6 L228.3,232.5 L229.7,231.5 L231.1,230.4 L232.6,229.4 L234.1,228.4 L235.6,227.4 L237.2,226.4 L238.7,225.4 L240.3,224.5 L241.8,223.5 L243.4,222.6 L245.0,221.7 L246.6,220.8 L248.2,219.9 L249.7,219.0 L251.3,218.1 L252.9,217.3 L254.4,216.4 L255.9,215.6 L257.5,214.7 L259.0,213.9 L260.4,213.1 L261.9,212.3 L263.3,211.5 L264.7,210.7 L266.1,209.9 L267.4,209.1 L268.7,208.3 L269.9,207.5 L271.2,206.7 L272.3,205.9 L273.5,205.1 L274.6,204.3 L275.6,203.5 L276.6,202.7 L277.5,201.9 L278.4,201.1 L279.2,200.2 L280.0,199.4 L280.8,198.6 L281.4,197.7 L282.0,196.9 L282.6,196.0 L283.1,195.1 L283.5,194.2 L283.9,193.3 L284.2,192.4 L284.5,191.5 L284.7,190.6 L284.8,189.6 L284.9,188.7 L284.9,187.7 L284.8,186.8 L284.7,185.8 L284.6,184.8 L284.3,183.8 L284.0,182.8 L283.7,181.8 L283.3,180.8 L282.8,179.7 L282.3,178.7 L281.7,177.7 L281.1,176.6 L280.4,175.6 M218.9,147.3 L217.3,147.5 L215.6,147.7 L213.9,148.0 L212.3,148.4 L210.7,148.8 L209.1,149.3 L207.4,149.8 L205.9,150.3 L204.3,151.0 L202.7,151.6 L201.2,152.3 L199.6,153.1 L198.1,153.9 L196.6,154.8 L195.2,155.7 L193.7,156.6 L192.3,157.6 L190.9,158.7 L189.5,159.7 L188.1,160.8 L186.8,162.0 L185.5,163.2 L184.2,164.4 L182.9,165.7 L181.7,166.9 L180.4,168.3 L179.2,169.6 L178.1,170.9 L176.9,172.3 L175.8,173.7 L174.7,175.1 L173.7,176.6 L172.6,178.0 L171.6,179.5 L170.7,180.9 L169.7,182.4 L168.8,183.9 L167.9,185.3 L167.1,186.8 L166.2,188.3 L165.5,189.7 L164.7,191.2 L164.0,192.6 L163.3,194.0 L162.6,195.4 L162.0,196.8 L161.4,198.2 L160.8,199.5 L160.3,200.9 L159.8,202.2 L159.4,203.4 L159.0,204.7 L158.6,205.9 L158.3,207.1 L158.0,208.2 L157.7,209.3 L157.5,210.4 L157.3,211.4 L157.2,212.4 L157.1,213.3;M239.9,281.3 L238.7,281.5 L237.4,281.6 L236.2,281.7 L235.1,281.8 L233.9,281.7 L232.7,281.7 L231.6,281.5 L230.5,281.3 L229.4,281.1 L228.3,280.8 L227.3,280.5 L226.3,280.1 L225.3,279.6 L224.4,279.1 L223.5,278.6 L222.7,278.0 L221.9,277.3 L221.1,276.7 L220.4,275.9 L219.7,275.2 L219.1,274.4 L218.6,273.5 L218.1,272.6 L217.6,271.7 L217.2,270.8 L216.9,269.8 L216.6,268.8 L216.4,267.7 L216.2,266.6 L216.1,265.5 L216.1,264.4 L216.1,263.3 L216.2,262.1 L216.3,260.9 L216.5,259.7 L216.8,258.5 L217.1,257.2 L217.5,256.0 L217.9,254.7 L218.4,253.5 L218.9,252.2 L219.6,250.9 L220.2,249.6 L220.9,248.3 L221.7,247.0 L222.5,245.7 L223.4,244.5 L224.3,243.2 L225.3,241.9 L226.3,240.6 L227.4,239.3 L228.5,238.0 L229.6,236.8 L230.8,235.5 L232.0,234.3 L233.2,233.0 L234.5,231.8 L235.8,230.6 L237.1,229.4 L238.5,228.2 L239.9,227.0 L241.2,225.9 L242.7,224.7 L244.1,223.6 L245.5,222.4 L246.9,221.3 L248.4,220.2 L249.8,219.1 L251.2,218.0 L252.7,217.0 L254.1,215.9 L255.5,214.9 L256.9,213.9 L258.3,212.8 L259.7,211.8 L261.1,210.8 L262.4,209.9 L263.7,208.9 L265.0,207.9 L266.2,207.0 L267.5,206.0 L268.7,205.1 L269.8,204.1 L270.9,203.2 L272.0,202.3 L273.0,201.3 L274.0,200.4 L275.0,199.5 L275.9,198.6 L276.7,197.7 L277.5,196.8 L278.3,195.9 L279.0,195.0 L279.6,194.1 L280.2,193.1 L280.7,192.2 L281.2,191.3 L281.6,190.4 L282.0,189.5 L282.2,188.6 L282.5,187.6 L282.7,186.7 L282.8,185.8 L282.8,184.9 L282.8,183.9 L282.7,183.0 L282.6,182.0 L282.4,181.1 L282.2,180.1 L281.8,179.2 L281.5,178.2 L281.0,177.3 L280.5,176.3 L280.0,175.3 L279.4,174.4 L278.7,173.4 L278.0,172.4 M211.4,148.4 L209.9,148.8 L208.3,149.2 L206.7,149.7 L205.2,150.2 L203.7,150.8 L202.2,151.5 L200.7,152.1 L199.3,152.9 L197.8,153.7 L196.4,154.5 L195.0,155.4 L193.7,156.3 L192.3,157.3 L191.0,158.3 L189.7,159.4 L188.4,160.5 L187.1,161.6 L185.9,162.8 L184.7,164.0 L183.5,165.3 L182.4,166.6 L181.2,167.9 L180.1,169.3 L179.0,170.7 L178.0,172.1 L176.9,173.5 L175.9,175.0 L174.9,176.5 L174.0,177.9 L173.0,179.5 L172.1,181.0 L171.2,182.5 L170.4,184.1 L169.6,185.6 L168.8,187.2 L168.0,188.8 L167.2,190.3 L166.5,191.9 L165.8,193.4 L165.1,195.0 L164.5,196.5 L163.9,198.1 L163.3,199.6 L162.7,201.1 L162.2,202.5 L161.7,204.0 L161.2,205.4 L160.7,206.8 L160.3,208.2 L159.9,209.6 L159.5,210.9 L159.2,212.1 L158.9,213.4 L158.6,214.6 L158.4,215.8 L158.2,216.9 L158.0,218.0 L157.8,219.0 L157.7,220.0 L157.6,221.0 L157.6,221.9 L157.6,222.8 L157.6,223.6;M246.3,279.5 L245.2,279.8 L244.1,280.0 L243.0,280.2 L242.0,280.3 L240.9,280.3 L239.9,280.3 L238.8,280.2 L237.8,280.1 L236.8,279.9 L235.9,279.7 L234.9,279.4 L234.0,279.1 L233.1,278.7 L232.3,278.2 L231.5,277.7 L230.7,277.2 L230.0,276.6 L229.3,276.0 L228.6,275.3 L228.0,274.5 L227.5,273.7 L226.9,272.9 L226.5,272.0 L226.1,271.1 L225.7,270.2 L225.4,269.2 L225.2,268.2 L225.0,267.1 L224.8,266.0 L224.7,264.9 L224.7,263.8 L224.7,262.6 L224.8,261.4 L224.9,260.2 L225.1,258.9 L225.4,257.7 L225.7,256.4 L226.0,255.1 L226.4,253.8 L226.9,252.4 L227.4,251.1 L228.0,249.7 L228.6,248.4 L229.3,247.0 L230.0,245.6 L230.8,244.2 L231.6,242.8 L232.4,241.4 L233.3,240.0 L234.2,238.7 L235.2,237.3 L236.2,235.9 L237.3,234.5 L238.3,233.1 L239.5,231.8 L240.6,230.4 L241.7,229.0 L242.9,227.7 L244.1,226.4 L245.4,225.0 L246.6,223.7 L247.8,222.4 L249.1,221.1 L250.4,219.8 L251.6,218.6 L252.9,217.3 L254.2,216.1 L255.4,214.8 L256.7,213.6 L258.0,212.4 L259.2,211.2 L260.4,210.0 L261.7,208.9 L262.9,207.7 L264.0,206.6 L265.2,205.5 L266.3,204.3 L267.4,203.2 L268.5,202.1 L269.5,201.1 L270.5,200.0 L271.5,198.9 L272.4,197.9 L273.3,196.9 L274.1,195.8 L274.9,194.8 L275.6,193.8 L276.3,192.8 L277.0,191.8 L277.6,190.8 L278.1,189.8 L278.6,188.9 L279.0,187.9 L279.4,186.9 L279.7,186.0 L280.0,185.0 L280.2,184.1 L280.3,183.1 L280.4,182.2 L280.5,181.2 L280.4,180.3 L280.3,179.4 L280.2,178.4 L280.0,177.5 L279.7,176.6 L279.3,175.7 L279.0,174.8 L278.5,173.8 L278.0,172.9 L277.4,172.0 L276.8,171.1 L276.1,170.2 L275.4,169.3 M205.7,149.8 L204.2,150.4 L202.7,150.9 L201.3,151.5 L199.9,152.2 L198.5,152.9 L197.1,153.6 L195.8,154.4 L194.4,155.3 L193.1,156.2 L191.9,157.1 L190.6,158.1 L189.4,159.1 L188.2,160.2 L187.0,161.3 L185.9,162.5 L184.8,163.7 L183.7,164.9 L182.6,166.2 L181.6,167.5 L180.6,168.8 L179.6,170.2 L178.7,171.6 L177.7,173.1 L176.8,174.6 L175.9,176.1 L175.1,177.6 L174.2,179.1 L173.4,180.7 L172.6,182.3 L171.9,183.9 L171.1,185.5 L170.4,187.1 L169.7,188.7 L169.1,190.4 L168.4,192.0 L167.8,193.6 L167.2,195.3 L166.6,196.9 L166.1,198.6 L165.5,200.2 L165.0,201.8 L164.5,203.4 L164.1,205.0 L163.6,206.6 L163.2,208.1 L162.8,209.6 L162.4,211.1 L162.0,212.6 L161.7,214.1 L161.4,215.5 L161.1,216.9 L160.8,218.2 L160.5,219.5 L160.3,220.8 L160.1,222.1 L159.9,223.3 L159.8,224.4 L159.6,225.5 L159.5,226.6 L159.4,227.6 L159.4,228.6 L159.3,229.5 L159.3,230.3 L159.3,231.2 L159.4,231.9 L159.5,232.6 L159.6,233.3;M252.6,277.1 L251.7,277.4 L250.7,277.7 L249.8,277.9 L248.8,278.1 L247.9,278.2 L246.9,278.2 L246.0,278.2 L245.1,278.1 L244.2,278.0 L243.4,277.8 L242.5,277.6 L241.7,277.3 L240.9,276.9 L240.2,276.5 L239.4,276.1 L238.7,275.5 L238.1,275.0 L237.4,274.4 L236.9,273.7 L236.3,273.0 L235.8,272.2 L235.3,271.4 L234.9,270.5 L234.5,269.6 L234.2,268.7 L233.9,267.7 L233.7,266.6 L233.5,265.6 L233.4,264.5 L233.3,263.3 L233.3,262.1 L233.3,260.9 L233.3,259.7 L233.5,258.4 L233.6,257.2 L233.9,255.8 L234.1,254.5 L234.4,253.1 L234.8,251.8 L235.2,250.4 L235.7,248.9 L236.2,247.5 L236.8,246.1 L237.4,244.6 L238.0,243.2 L238.7,241.7 L239.4,240.2 L240.2,238.7 L241.0,237.2 L241.8,235.7 L242.7,234.2 L243.5,232.8 L244.5,231.3 L245.4,229.8 L246.4,228.3 L247.4,226.8 L248.4,225.3 L249.4,223.9 L250.5,222.4 L251.6,221.0 L252.6,219.5 L253.7,218.1 L254.8,216.7 L255.9,215.3 L257.0,213.9 L258.1,212.5 L259.1,211.2 L260.2,209.8 L261.3,208.5 L262.3,207.2 L263.4,205.8 L264.4,204.6 L265.4,203.3 L266.3,202.0 L267.3,200.8 L268.2,199.5 L269.1,198.3 L270.0,197.1 L270.8,195.9 L271.6,194.8 L272.3,193.6 L273.0,192.5 L273.7,191.4 L274.3,190.2 L274.9,189.1 L275.4,188.1 L275.9,187.0 L276.3,185.9 L276.7,184.9 L277.0,183.9 L277.3,182.8 L277.5,181.8 L277.7,180.8 L277.8,179.9 L277.9,178.9 L277.9,177.9 L277.8,177.0 L277.7,176.0 L277.5,175.1 L277.2,174.2 L276.9,173.3 L276.6,172.4 L276.2,171.5 L275.7,170.6 L275.2,169.7 L274.6,168.9 L273.9,168.0 L273.2,167.2 L272.5,166.4 M201.4,151.3 L200.0,151.8 L198.6,152.4 L197.3,153.1 L195.9,153.8 L194.7,154.6 L193.4,155.4 L192.2,156.2 L191.0,157.1 L189.8,158.1 L188.7,159.1 L187.5,160.1 L186.5,161.2 L185.4,162.3 L184.4,163.4 L183.4,164.6 L182.4,165.9 L181.5,167.1 L180.6,168.5 L179.7,169.8 L178.9,171.2 L178.0,172.6 L177.3,174.1 L176.5,175.6 L175.7,177.1 L175.0,178.6 L174.3,180.2 L173.7,181.8 L173.0,183.4 L172.4,185.0 L171.8,186.6 L171.2,188.3 L170.7,190.0 L170.2,191.6 L169.7,193.3 L169.2,195.0 L168.7,196.7 L168.3,198.4 L167.8,200.1 L167.4,201.8 L167.0,203.5 L166.6,205.2 L166.3,206.9 L165.9,208.6 L165.6,210.2 L165.3,211.8 L165.0,213.4 L164.7,215.0 L164.5,216.6 L164.2,218.1 L164.0,219.7 L163.7,221.1 L163.5,222.6 L163.3,224.0 L163.2,225.4 L163.0,226.7 L162.8,228.0 L162.7,229.3 L162.6,230.5 L162.5,231.7 L162.4,232.8 L162.3,233.8 L162.3,234.9 L162.2,235.8 L162.2,236.8 L162.2,237.6 L162.2,238.4 L162.2,239.2 L162.3,239.9 L162.3,240.5 L162.4,241.1 L162.5,241.7 L162.7,242.1;M258.8,274.0 L258.0,274.4 L257.1,274.7 L256.3,274.9 L255.5,275.1 L254.7,275.3 L253.9,275.4 L253.1,275.4 L252.3,275.4 L251.5,275.3 L250.8,275.1 L250.0,274.9 L249.3,274.6 L248.6,274.3 L247.9,273.9 L247.3,273.5 L246.6,273.0 L246.1,272.5 L245.5,271.8 L245.0,271.2 L244.5,270.5 L244.0,269.7 L243.6,268.9 L243.2,268.0 L242.9,267.1 L242.6,266.2 L242.3,265.2 L242.1,264.1 L241.9,263.0 L241.8,261.9 L241.7,260.7 L241.6,259.5 L241.6,258.3 L241.7,257.0 L241.8,255.7 L241.9,254.4 L242.1,253.0 L242.3,251.6 L242.6,250.2 L242.9,248.8 L243.2,247.3 L243.6,245.8 L244.0,244.3 L244.5,242.8 L245.0,241.3 L245.6,239.7 L246.1,238.2 L246.7,236.6 L247.4,235.0 L248.1,233.5 L248.8,231.9 L249.5,230.3 L250.3,228.7 L251.0,227.1 L251.8,225.6 L252.7,224.0 L253.5,222.4 L254.3,220.8 L255.2,219.3 L256.1,217.7 L257.0,216.2 L257.8,214.6 L258.7,213.1 L259.6,211.6 L260.5,210.1 L261.4,208.6 L262.2,207.1 L263.1,205.7 L264.0,204.2 L264.8,202.8 L265.6,201.4 L266.4,200.0 L267.2,198.6 L267.9,197.2 L268.7,195.9 L269.4,194.6 L270.0,193.3 L270.7,192.0 L271.3,190.7 L271.8,189.5 L272.4,188.2 L272.8,187.0 L273.3,185.8 L273.7,184.7 L274.0,183.5 L274.3,182.4 L274.6,181.3 L274.8,180.2 L275.0,179.1 L275.1,178.1 L275.1,177.0 L275.1,176.0 L275.1,175.0 L275.0,174.0 L274.8,173.1 L274.6,172.1 L274.3,171.2 L274.0,170.3 L273.6,169.4 L273.2,168.5 L272.7,167.6 L272.1,166.8 L271.5,165.9 L270.8,165.1 L270.1,164.3 L269.3,163.6 L268.5,162.8 M195.7,153.7 L194.5,154.3 L193.2,155.1 L192.0,155.8 L190.8,156.6 L189.7,157.5 L188.6,158.4 L187.5,159.3 L186.4,160.3 L185.4,161.3 L184.5,162.4 L183.5,163.5 L182.6,164.6 L181.7,165.8 L180.9,167.0 L180.1,168.3 L179.3,169.6 L178.5,170.9 L177.8,172.3 L177.2,173.7 L176.5,175.1 L175.9,176.6 L175.3,178.1 L174.7,179.6 L174.2,181.2 L173.7,182.8 L173.2,184.4 L172.7,186.0 L172.3,187.7 L171.9,189.3 L171.5,191.0 L171.1,192.7 L170.8,194.4 L170.4,196.1 L170.1,197.9 L169.8,199.6 L169.6,201.3 L169.3,203.1 L169.1,204.8 L168.8,206.6 L168.6,208.3 L168.4,210.0 L168.2,211.7 L168.1,213.5 L167.9,215.1 L167.7,216.8 L167.6,218.5 L167.4,220.1 L167.3,221.7 L167.2,223.3 L167.1,224.9 L167.0,226.4 L166.8,227.9 L166.8,229.4 L166.7,230.8 L166.6,232.2 L166.5,233.6 L166.4,234.9 L166.4,236.1 L166.3,237.4 L166.3,238.5 L166.2,239.7 L166.2,240.7 L166.2,241.8 L166.1,242.7 L166.1,243.7 L166.1,244.5 L166.1,245.3 L166.1,246.1 L166.2,246.8 L166.2,247.4 L166.3,248.0 L166.3,248.5 L166.4,249.0 L166.5,249.4 L166.6,249.8;M264.6,270.2 L264.0,270.6 L263.3,271.0 L262.6,271.3 L261.9,271.5 L261.2,271.7 L260.6,271.8 L259.9,271.8 L259.2,271.8 L258.6,271.8 L257.9,271.6 L257.3,271.4 L256.6,271.2 L256.0,270.9 L255.4,270.5 L254.9,270.1 L254.3,269.6 L253.8,269.0 L253.3,268.4 L252.8,267.8 L252.4,267.1 L251.9,266.3 L251.6,265.5 L251.2,264.6 L250.9,263.7 L250.6,262.7 L250.3,261.7 L250.1,260.6 L249.9,259.5 L249.8,258.4 L249.7,257.2 L249.6,255.9 L249.6,254.7 L249.6,253.4 L249.6,252.0 L249.7,250.6 L249.9,249.2 L250.0,247.8 L250.2,246.3 L250.4,244.8 L250.7,243.3 L251.0,241.8 L251.3,240.2 L251.7,238.6 L252.1,237.0 L252.5,235.4 L253.0,233.8 L253.5,232.2 L254.0,230.5 L254.5,228.9 L255.0,227.2 L255.6,225.6 L256.2,223.9 L256.8,222.2 L257.4,220.6 L258.1,218.9 L258.7,217.2 L259.4,215.6 L260.1,214.0 L260.7,212.3 L261.4,210.7 L262.1,209.1 L262.7,207.5 L263.4,205.9 L264.1,204.3 L264.7,202.7 L265.3,201.2 L266.0,199.7 L266.6,198.2 L267.2,196.7 L267.7,195.2 L268.3,193.7 L268.8,192.3 L269.3,190.9 L269.8,189.5 L270.2,188.1 L270.6,186.8 L271.0,185.5 L271.3,184.2 L271.6,182.9 L271.8,181.7 L272.1,180.4 L272.2,179.2 L272.4,178.1 L272.4,176.9 L272.5,175.8 L272.4,174.7 L272.4,173.6 L272.3,172.5 L272.1,171.5 L271.9,170.5 L271.6,169.5 L271.3,168.6 L270.9,167.6 L270.5,166.7 L270.0,165.8 L269.5,165.0 L268.9,164.1 L268.3,163.3 L267.6,162.5 L266.8,161.7 L266.0,161.0 L265.2,160.2 L264.3,159.5 M191.5,155.8 L190.3,156.6 L189.2,157.3 L188.1,158.2 L187.0,159.0 L186.0,159.9 L185.0,160.8 L184.0,161.8 L183.1,162.8 L182.2,163.9 L181.4,165.0 L180.6,166.1 L179.8,167.2 L179.1,168.4 L178.4,169.7 L177.7,170.9 L177.1,172.3 L176.5,173.6 L176.0,175.0 L175.5,176.4 L175.0,177.8 L174.5,179.3 L174.1,180.8 L173.7,182.3 L173.4,183.9 L173.1,185.4 L172.8,187.0 L172.5,188.7 L172.2,190.3 L172.0,192.0 L171.8,193.7 L171.6,195.4 L171.5,197.1 L171.3,198.8 L171.2,200.5 L171.1,202.3 L171.0,204.0 L171.0,205.8 L170.9,207.6 L170.9,209.3 L170.8,211.1 L170.8,212.8 L170.8,214.6 L170.8,216.3 L170.8,218.0 L170.8,219.8 L170.8,221.5 L170.8,223.2 L170.8,224.8 L170.8,226.5 L170.9,228.1 L170.9,229.7 L170.9,231.2 L170.9,232.8 L170.9,234.3 L171.0,235.8 L171.0,237.2 L171.0,238.6 L171.0,239.9 L171.0,241.3 L171.0,242.5 L171.0,243.8 L171.1,244.9 L171.1,246.1 L171.1,247.1 L171.1,248.2 L171.1,249.2 L171.1,250.1 L171.1,250.9 L171.1,251.8 L171.1,252.5 L171.1,253.2 L171.1,253.8 L171.1,254.4 L171.1,254.9 L171.1,255.4 L171.2,255.8 L171.2,256.1 L171.2,256.4 L171.3,256.6;M269.6,266.3 L269.1,266.6 L268.5,266.9 L268.0,267.2 L267.4,267.4 L266.9,267.5 L266.3,267.5 L265.8,267.5 L265.2,267.5 L264.7,267.4 L264.1,267.2 L263.6,266.9 L263.1,266.6 L262.5,266.3 L262.1,265.8 L261.6,265.3 L261.1,264.8 L260.7,264.2 L260.2,263.5 L259.8,262.8 L259.4,262.0 L259.1,261.2 L258.8,260.3 L258.4,259.4 L258.2,258.4 L257.9,257.3 L257.7,256.3 L257.5,255.1 L257.3,253.9 L257.2,252.7 L257.1,251.5 L257.0,250.1 L257.0,248.8 L257.0,247.4 L257.0,246.0 L257.0,244.5 L257.1,243.1 L257.2,241.6 L257.3,240.0 L257.5,238.4 L257.7,236.9 L257.9,235.2 L258.2,233.6 L258.4,232.0 L258.7,230.3 L259.0,228.6 L259.3,226.9 L259.7,225.2 L260.1,223.5 L260.5,221.8 L260.8,220.1 L261.3,218.4 L261.7,216.6 L262.1,214.9 L262.5,213.2 L263.0,211.5 L263.4,209.8 L263.9,208.1 L264.3,206.4 L264.8,204.7 L265.2,203.0 L265.7,201.4 L266.1,199.8 L266.5,198.1 L266.9,196.5 L267.3,194.9 L267.6,193.4 L268.0,191.8 L268.3,190.3 L268.6,188.8 L268.9,187.3 L269.2,185.9 L269.4,184.5 L269.6,183.0 L269.8,181.7 L269.9,180.3 L270.0,179.0 L270.0,177.7 L270.0,176.4 L270.0,175.2 L270.0,174.0 L269.9,172.8 L269.7,171.7 L269.5,170.6 L269.3,169.5 L269.0,168.4 L268.6,167.4 L268.3,166.4 L267.8,165.4 L267.4,164.5 L266.8,163.6 L266.3,162.7 L265.6,161.8 L265.0,161.0 L264.2,160.2 L263.5,159.4 L262.6,158.7 L261.8,158.0 L260.8,157.3 L259.9,156.7 M187.4,158.4 L186.3,159.2 L185.2,160.0 L184.2,160.9 L183.2,161.8 L182.3,162.7 L181.4,163.6 L180.6,164.6 L179.8,165.7 L179.0,166.7 L178.3,167.8 L177.7,169.0 L177.0,170.2 L176.5,171.4 L175.9,172.6 L175.4,173.9 L174.9,175.2 L174.5,176.5 L174.1,177.9 L173.8,179.3 L173.5,180.7 L173.2,182.1 L173.0,183.6 L172.8,185.1 L172.6,186.6 L172.5,188.2 L172.4,189.8 L172.3,191.4 L172.2,193.0 L172.2,194.6 L172.2,196.3 L172.2,198.0 L172.2,199.7 L172.3,201.4 L172.4,203.1 L172.5,204.8 L172.6,206.6 L172.7,208.3 L172.9,210.1 L173.0,211.8 L173.2,213.6 L173.3,215.3 L173.5,217.1 L173.7,218.8 L173.9,220.6 L174.1,222.3 L174.3,224.0 L174.4,225.7 L174.6,227.4 L174.8,229.1 L175.0,230.7 L175.2,232.4 L175.4,234.0 L175.5,235.6 L175.7,237.1 L175.8,238.6 L176.0,240.1 L176.1,241.6 L176.2,243.0 L176.3,244.4 L176.4,245.8 L176.5,247.1 L176.6,248.3 L176.7,249.6 L176.8,250.7 L176.8,251.9 L176.9,252.9 L176.9,254.0 L176.9,254.9 L176.9,255.9 L176.9,256.7 L176.9,257.5 L176.9,258.3 L176.9,259.0 L176.9,259.6 L176.8,260.2 L176.8,260.7 L176.8,261.2 L176.7,261.6 L176.7,261.9 L176.7,262.2 L176.6,262.4 L176.6,262.6 L176.6,262.7;M274.4,261.7 L274.0,262.0 L273.6,262.2 L273.2,262.4 L272.7,262.5 L272.3,262.5 L271.8,262.5 L271.4,262.5 L270.9,262.3 L270.5,262.2 L270.0,261.9 L269.6,261.6 L269.2,261.2 L268.7,260.8 L268.3,260.3 L267.9,259.7 L267.5,259.1 L267.1,258.4 L266.8,257.7 L266.4,256.9 L266.1,256.1 L265.7,255.2 L265.4,254.2 L265.2,253.2 L264.9,252.1 L264.6,251.0 L264.4,249.9 L264.2,248.7 L264.0,247.4 L263.9,246.1 L263.8,244.8 L263.7,243.4 L263.6,242.0 L263.5,240.5 L263.5,239.1 L263.4,237.5 L263.4,236.0 L263.5,234.4 L263.5,232.8 L263.6,231.2 L263.7,229.5 L263.8,227.9 L263.9,226.2 L264.0,224.5 L264.2,222.8 L264.3,221.0 L264.5,219.3 L264.7,217.5 L264.9,215.8 L265.1,214.0 L265.3,212.3 L265.5,210.5 L265.7,208.8 L265.9,207.0 L266.2,205.3 L266.4,203.5 L266.6,201.8 L266.8,200.1 L267.0,198.4 L267.2,196.7 L267.4,195.0 L267.6,193.4 L267.7,191.7 L267.9,190.1 L268.0,188.5 L268.1,186.9 L268.2,185.4 L268.2,183.9 L268.3,182.4 L268.3,180.9 L268.3,179.5 L268.2,178.1 L268.1,176.7 L268.0,175.3 L267.9,174.0 L267.7,172.7 L267.5,171.5 L267.2,170.3 L266.9,169.1 L266.6,167.9 L266.2,166.8 L265.8,165.7 L265.3,164.7 L264.8,163.6 L264.3,162.7 L263.7,161.7 L263.0,160.8 L262.4,159.9 L261.6,159.1 L260.9,158.3 L260.1,157.5 L259.2,156.8 L258.3,156.1 L257.3,155.4 L256.4,154.8 L255.3,154.2 M183.3,161.3 L182.3,162.1 L181.4,163.0 L180.5,163.9 L179.6,164.8 L178.8,165.8 L178.0,166.8 L177.3,167.8 L176.6,168.9 L176.0,169.9 L175.4,171.1 L174.9,172.2 L174.4,173.4 L173.9,174.6 L173.5,175.8 L173.2,177.1 L172.9,178.3 L172.6,179.6 L172.4,181.0 L172.2,182.4 L172.1,183.7 L171.9,185.2 L171.9,186.6 L171.9,188.1 L171.9,189.6 L171.9,191.1 L172.0,192.6 L172.1,194.2 L172.2,195.8 L172.4,197.4 L172.6,199.0 L172.8,200.6 L173.0,202.3 L173.3,203.9 L173.6,205.6 L173.9,207.3 L174.2,209.0 L174.5,210.7 L174.9,212.4 L175.2,214.1 L175.6,215.8 L176.0,217.6 L176.3,219.3 L176.7,221.0 L177.1,222.7 L177.5,224.4 L177.9,226.1 L178.2,227.8 L178.6,229.5 L179.0,231.2 L179.3,232.9 L179.7,234.5 L180.0,236.1 L180.4,237.7 L180.7,239.3 L181.0,240.9 L181.3,242.4 L181.6,243.9 L181.8,245.4 L182.1,246.8 L182.3,248.2 L182.5,249.6 L182.7,250.9 L182.9,252.2 L183.0,253.5 L183.2,254.7 L183.3,255.8 L183.4,257.0 L183.5,258.0 L183.5,259.1 L183.6,260.0 L183.6,260.9 L183.6,261.8 L183.6,262.6 L183.6,263.4 L183.5,264.1 L183.5,264.7 L183.4,265.3 L183.3,265.8 L183.2,266.3 L183.1,266.7 L183.0,267.0 L182.9,267.3 L182.8,267.6 L182.6,267.7 L182.5,267.8 L182.4,267.9 L182.2,267.8;M278.9,256.4 L278.6,256.6 L278.3,256.7 L278.0,256.8 L277.7,256.9 L277.3,256.9 L277.0,256.8 L276.6,256.6 L276.3,256.4 L275.9,256.2 L275.5,255.8 L275.2,255.5 L274.8,255.0 L274.4,254.5 L274.1,253.9 L273.7,253.3 L273.3,252.6 L273.0,251.8 L272.7,251.0 L272.3,250.2 L272.0,249.2 L271.7,248.3 L271.4,247.2 L271.1,246.2 L270.8,245.0 L270.6,243.9 L270.3,242.6 L270.1,241.4 L269.9,240.0 L269.7,238.7 L269.5,237.3 L269.3,235.8 L269.2,234.4 L269.0,232.9 L268.9,231.3 L268.8,229.7 L268.7,228.1 L268.6,226.5 L268.5,224.9 L268.4,223.2 L268.4,221.5 L268.3,219.8 L268.3,218.1 L268.3,216.3 L268.2,214.6 L268.2,212.8 L268.2,211.1 L268.2,209.3 L268.2,207.5 L268.2,205.8 L268.2,204.0 L268.2,202.2 L268.2,200.5 L268.2,198.7 L268.2,197.0 L268.1,195.3 L268.1,193.5 L268.1,191.9 L268.0,190.2 L267.9,188.5 L267.8,186.9 L267.7,185.3 L267.6,183.7 L267.5,182.1 L267.3,180.5 L267.1,179.0 L266.9,177.5 L266.7,176.1 L266.4,174.7 L266.1,173.3 L265.8,171.9 L265.4,170.6 L265.0,169.3 L264.6,168.1 L264.2,166.8 L263.7,165.7 L263.2,164.5 L262.6,163.4 L262.0,162.4 L261.4,161.3 L260.7,160.3 L260.0,159.4 L259.2,158.5 L258.4,157.6 L257.6,156.8 L256.7,156.0 L255.8,155.3 L254.9,154.6 L253.9,153.9 L252.9,153.3 L251.8,152.7 L250.7,152.1 L249.5,151.6 M179.5,164.5 L178.6,165.4 L177.7,166.3 L176.9,167.3 L176.2,168.2 L175.4,169.2 L174.8,170.3 L174.2,171.3 L173.6,172.4 L173.1,173.5 L172.6,174.6 L172.2,175.7 L171.9,176.9 L171.6,178.1 L171.3,179.3 L171.1,180.5 L170.9,181.8 L170.8,183.1 L170.7,184.4 L170.7,185.7 L170.7,187.1 L170.8,188.4 L170.9,189.8 L171.0,191.2 L171.2,192.7 L171.4,194.1 L171.7,195.6 L172.0,197.1 L172.3,198.6 L172.6,200.2 L173.0,201.7 L173.4,203.3 L173.8,204.9 L174.3,206.5 L174.8,208.1 L175.3,209.7 L175.8,211.3 L176.3,212.9 L176.9,214.6 L177.4,216.2 L178.0,217.9 L178.6,219.6 L179.2,221.2 L179.7,222.9 L180.3,224.6 L180.9,226.2 L181.5,227.9 L182.1,229.6 L182.6,231.2 L183.2,232.9 L183.8,234.5 L184.3,236.1 L184.8,237.7 L185.3,239.3 L185.8,240.9 L186.3,242.5 L186.8,244.0 L187.2,245.5 L187.7,247.0 L188.1,248.5 L188.4,249.9 L188.8,251.3 L189.1,252.7 L189.4,254.0 L189.7,255.3 L190.0,256.6 L190.2,257.8 L190.4,259.0 L190.6,260.2 L190.7,261.3 L190.8,262.3 L190.9,263.3 L191.0,264.3 L191.0,265.2 L191.0,266.1 L191.0,266.9 L191.0,267.7 L190.9,268.4 L190.8,269.0 L190.7,269.6 L190.6,270.1 L190.4,270.6 L190.3,271.0 L190.1,271.4 L189.9,271.7 L189.7,272.0 L189.4,272.1 L189.2,272.3 L188.9,272.3 L188.7,272.3 L188.4,272.3;M283.0,250.4 L282.8,250.6 L282.6,250.6 L282.4,250.6 L282.1,250.6 L281.9,250.5 L281.6,250.3 L281.3,250.1 L281.0,249.8 L280.7,249.4 L280.4,249.0 L280.1,248.6 L279.8,248.0 L279.4,247.4 L279.1,246.8 L278.8,246.1 L278.4,245.3 L278.1,244.5 L277.8,243.6 L277.4,242.6 L277.1,241.7 L276.8,240.6 L276.5,239.5 L276.2,238.4 L275.8,237.2 L275.5,235.9 L275.2,234.6 L274.9,233.3 L274.7,231.9 L274.4,230.5 L274.1,229.1 L273.8,227.6 L273.6,226.1 L273.3,224.5 L273.1,222.9 L272.8,221.3 L272.6,219.7 L272.4,218.0 L272.1,216.4 L271.9,214.7 L271.7,213.0 L271.5,211.2 L271.2,209.5 L271.0,207.8 L270.8,206.0 L270.6,204.3 L270.4,202.5 L270.2,200.7 L269.9,199.0 L269.7,197.2 L269.5,195.5 L269.2,193.8 L269.0,192.0 L268.7,190.3 L268.4,188.6 L268.2,187.0 L267.9,185.3 L267.5,183.7 L267.2,182.0 L266.9,180.5 L266.5,178.9 L266.1,177.3 L265.7,175.8 L265.3,174.4 L264.8,172.9 L264.3,171.5 L263.8,170.1 L263.3,168.8 L262.7,167.5 L262.1,166.2 L261.5,165.0 L260.9,163.8 L260.2,162.6 L259.5,161.5 L258.8,160.4 L258.0,159.4 L257.2,158.4 L256.3,157.5 L255.5,156.6 L254.5,155.7 L253.6,154.9 L252.6,154.2 L251.6,153.4 L250.6,152.8 L249.5,152.1 L248.4,151.5 L247.2,151.0 L246.0,150.5 L244.8,150.0 L243.6,149.6 M175.9,168.0 L175.1,169.0 L174.3,170.0 L173.6,170.9 L172.9,172.0 L172.3,173.0 L171.8,174.0 L171.3,175.1 L170.8,176.2 L170.4,177.3 L170.1,178.4 L169.8,179.5 L169.5,180.7 L169.4,181.9 L169.2,183.1 L169.1,184.3 L169.1,185.5 L169.1,186.8 L169.2,188.0 L169.3,189.3 L169.5,190.6 L169.7,191.9 L170.0,193.3 L170.3,194.6 L170.6,196.0 L171.0,197.4 L171.4,198.8 L171.9,200.2 L172.4,201.6 L172.9,203.1 L173.5,204.5 L174.1,206.0 L174.7,207.5 L175.3,209.0 L176.0,210.5 L176.7,212.1 L177.4,213.6 L178.1,215.2 L178.9,216.7 L179.6,218.3 L180.4,219.9 L181.2,221.4 L181.9,223.0 L182.7,224.6 L183.5,226.2 L184.3,227.8 L185.1,229.4 L185.8,231.0 L186.6,232.6 L187.4,234.1 L188.1,235.7 L188.9,237.3 L189.6,238.8 L190.3,240.4 L191.0,241.9 L191.7,243.5 L192.3,245.0 L192.9,246.5 L193.5,247.9 L194.1,249.4 L194.7,250.8 L195.2,252.3 L195.7,253.6 L196.1,255.0 L196.5,256.3 L196.9,257.6 L197.3,258.9 L197.6,260.1 L197.9,261.3 L198.2,262.5 L198.4,263.6 L198.6,264.7 L198.7,265.8 L198.8,266.8 L198.9,267.7 L199.0,268.6 L199.0,269.5 L199.0,270.3 L198.9,271.1 L198.8,271.8 L198.7,272.4 L198.6,273.1 L198.4,273.6 L198.2,274.1 L198.0,274.6 L197.7,274.9 L197.5,275.3 L197.2,275.5 L196.8,275.8 L196.5,275.9 L196.1,276.0 L195.8,276.0 L195.4,276.0 L195.0,275.9;M286.5,243.9 L286.4,243.9 L286.3,243.9 L286.1,243.8 L286.0,243.6 L285.8,243.4 L285.6,243.2 L285.3,242.9 L285.1,242.5 L284.8,242.0 L284.5,241.5 L284.3,241.0 L283.9,240.4 L283.6,239.7 L283.3,239.0 L283.0,238.2 L282.6,237.3 L282.3,236.4 L281.9,235.5 L281.6,234.5 L281.2,233.4 L280.9,232.3 L280.5,231.1 L280.1,229.9 L279.7,228.7 L279.3,227.4 L279.0,226.1 L278.6,224.7 L278.2,223.3 L277.8,221.8 L277.4,220.3 L277.0,218.8 L276.6,217.3 L276.3,215.7 L275.9,214.1 L275.5,212.5 L275.1,210.9 L274.7,209.2 L274.3,207.5 L273.9,205.8 L273.5,204.1 L273.1,202.4 L272.6,200.7 L272.2,199.0 L271.8,197.3 L271.4,195.6 L270.9,193.8 L270.5,192.1 L270.0,190.4 L269.5,188.7 L269.0,187.0 L268.5,185.4 L268.0,183.7 L267.5,182.1 L267.0,180.5 L266.4,178.9 L265.9,177.3 L265.3,175.8 L264.7,174.3 L264.0,172.8 L263.4,171.3 L262.7,169.9 L262.0,168.5 L261.3,167.2 L260.6,165.9 L259.8,164.6 L259.0,163.4 L258.2,162.2 L257.4,161.1 L256.5,159.9 L255.6,158.9 L254.7,157.9 L253.8,156.9 L252.8,156.0 L251.8,155.1 L250.8,154.2 L249.7,153.5 L248.6,152.7 L247.5,152.0 L246.3,151.4 L245.2,150.8 L244.0,150.2 L242.7,149.7 L241.5,149.3 L240.2,148.9 L238.9,148.5 L237.5,148.2 M173.3,170.8 L172.6,171.8 L171.8,172.8 L171.2,173.9 L170.5,174.9 L170.0,176.0 L169.5,177.0 L169.0,178.1 L168.6,179.2 L168.3,180.3 L168.0,181.4 L167.8,182.5 L167.6,183.6 L167.5,184.8 L167.4,185.9 L167.4,187.1 L167.4,188.3 L167.5,189.5 L167.7,190.7 L167.9,191.9 L168.2,193.2 L168.5,194.4 L168.8,195.7 L169.2,196.9 L169.7,198.2 L170.2,199.5 L170.7,200.8 L171.3,202.1 L171.9,203.5 L172.6,204.8 L173.3,206.2 L174.0,207.5 L174.7,208.9 L175.5,210.3 L176.4,211.7 L177.2,213.1 L178.1,214.5 L179.0,215.9 L179.9,217.4 L180.8,218.8 L181.7,220.3 L182.7,221.7 L183.7,223.2 L184.6,224.7 L185.6,226.2 L186.6,227.6 L187.6,229.1 L188.6,230.6 L189.5,232.1 L190.5,233.6 L191.5,235.1 L192.4,236.6 L193.3,238.1 L194.3,239.6 L195.2,241.0 L196.1,242.5 L196.9,244.0 L197.7,245.4 L198.6,246.9 L199.3,248.3 L200.1,249.7 L200.8,251.1 L201.5,252.5 L202.2,253.9 L202.8,255.2 L203.4,256.5 L203.9,257.8 L204.5,259.1 L204.9,260.4 L205.4,261.6 L205.8,262.8 L206.1,263.9 L206.4,265.1 L206.7,266.2 L206.9,267.2 L207.1,268.3 L207.2,269.3 L207.3,270.2 L207.4,271.1 L207.4,272.0 L207.4,272.8 L207.3,273.6 L207.2,274.3 L207.1,275.0 L206.9,275.6 L206.7,276.2 L206.4,276.7 L206.2,277.2 L205.8,277.6 L205.5,277.9 L205.1,278.3 L204.7,278.5 L204.3,278.7 L203.8,278.8 L203.3,278.9 L202.8,279.0 L202.3,278.9 L201.8,278.8;M289.4,236.7 L289.4,236.7 L289.3,236.5 L289.2,236.3 L289.1,236.1 L288.9,235.8 L288.7,235.4 L288.5,235.0 L288.3,234.6 L288.0,234.0 L287.8,233.4 L287.5,232.8 L287.2,232.1 L286.9,231.4 L286.5,230.6 L286.2,229.7 L285.8,228.8 L285.4,227.8 L285.0,226.8 L284.6,225.7 L284.2,224.6 L283.7,223.5 L283.3,222.3 L282.8,221.0 L282.4,219.7 L281.9,218.4 L281.4,217.0 L280.9,215.7 L280.4,214.2 L279.9,212.8 L279.3,211.3 L278.8,209.7 L278.3,208.2 L277.7,206.6 L277.2,205.1 L276.6,203.4 L276.0,201.8 L275.4,200.2 L274.9,198.6 L274.3,196.9 L273.6,195.2 L273.0,193.6 L272.4,191.9 L271.7,190.3 L271.1,188.6 L270.4,187.0 L269.7,185.3 L269.1,183.7 L268.3,182.1 L267.6,180.5 L266.9,178.9 L266.1,177.3 L265.4,175.8 L264.6,174.3 L263.8,172.8 L263.0,171.3 L262.2,169.9 L261.3,168.5 L260.4,167.2 L259.5,165.8 L258.6,164.5 L257.7,163.3 L256.7,162.1 L255.8,160.9 L254.8,159.8 L253.7,158.7 L252.7,157.6 L251.6,156.6 L250.5,155.7 L249.4,154.8 L248.3,153.9 L247.1,153.1 L246.0,152.4 L244.7,151.7 L243.5,151.0 L242.3,150.4 L241.0,149.8 L239.7,149.3 L238.4,148.9 L237.0,148.5 L235.7,148.1 L234.3,147.8 L232.9,147.6 L231.4,147.4 L230.0,147.2 M171.0,173.8 L170.2,174.8 L169.6,175.9 L168.9,176.9 L168.3,178.0 L167.8,179.1 L167.4,180.2 L167.0,181.3 L166.6,182.4 L166.3,183.5 L166.1,184.6 L165.9,185.7 L165.8,186.9 L165.7,188.0 L165.7,189.1 L165.7,190.3 L165.9,191.4 L166.0,192.6 L166.2,193.7 L166.5,194.9 L166.8,196.1 L167.2,197.2 L167.7,198.4 L168.1,199.6 L168.7,200.8 L169.3,202.0 L169.9,203.2 L170.6,204.4 L171.3,205.7 L172.1,206.9 L172.9,208.1 L173.7,209.4 L174.6,210.6 L175.5,211.9 L176.5,213.2 L177.4,214.4 L178.5,215.7 L179.5,217.0 L180.5,218.3 L181.6,219.6 L182.7,220.9 L183.8,222.3 L185.0,223.6 L186.1,224.9 L187.3,226.3 L188.4,227.6 L189.6,229.0 L190.8,230.3 L191.9,231.7 L193.1,233.1 L194.2,234.4 L195.4,235.8 L196.5,237.2 L197.7,238.5 L198.8,239.9 L199.9,241.3 L200.9,242.7 L202.0,244.0 L203.0,245.4 L204.0,246.7 L205.0,248.1 L205.9,249.4 L206.8,250.8 L207.7,252.1 L208.5,253.4 L209.3,254.7 L210.1,256.0 L210.8,257.3 L211.5,258.5 L212.1,259.8 L212.7,261.0 L213.3,262.2 L213.8,263.3 L214.2,264.5 L214.6,265.6 L215.0,266.7 L215.3,267.8 L215.6,268.8 L215.8,269.8 L215.9,270.8 L216.1,271.7 L216.1,272.6 L216.1,273.5 L216.1,274.3 L216.0,275.1 L215.9,275.8 L215.8,276.5 L215.6,277.1 L215.3,277.7 L215.0,278.3 L214.7,278.8 L214.3,279.3 L213.9,279.7 L213.4,280.0 L212.9,280.3 L212.4,280.6 L211.9,280.8 L211.3,280.9 L210.7,281.0 L210.0,281.1 L209.4,281.0 L208.7,281.0;M291.5,228.9 L291.5,228.7 L291.4,228.4 L291.3,228.1 L291.1,227.7 L291.0,227.2 L290.8,226.7 L290.5,226.2 L290.3,225.6 L290.0,224.9 L289.7,224.2 L289.3,223.4 L289.0,222.6 L288.6,221.7 L288.2,220.8 L287.8,219.8 L287.3,218.8 L286.8,217.8 L286.4,216.7 L285.8,215.5 L285.3,214.3 L284.8,213.1 L284.2,211.8 L283.6,210.5 L283.0,209.2 L282.4,207.8 L281.8,206.4 L281.1,205.0 L280.5,203.5 L279.8,202.1 L279.1,200.6 L278.4,199.1 L277.6,197.5 L276.9,196.0 L276.2,194.4 L275.4,192.9 L274.6,191.3 L273.8,189.7 L273.0,188.1 L272.2,186.6 L271.3,185.0 L270.5,183.4 L269.6,181.9 L268.7,180.3 L267.8,178.8 L266.9,177.2 L266.0,175.7 L265.0,174.3 L264.1,172.8 L263.1,171.4 L262.1,169.9 L261.1,168.6 L260.1,167.2 L259.0,165.9 L257.9,164.6 L256.9,163.3 L255.8,162.1 L254.6,160.9 L253.5,159.8 L252.3,158.7 L251.2,157.7 L250.0,156.7 L248.8,155.7 L247.5,154.8 L246.3,153.9 L245.0,153.1 L243.7,152.3 L242.4,151.6 L241.1,151.0 L239.8,150.3 L238.4,149.8 L237.0,149.3 L235.6,148.8 L234.2,148.4 L232.8,148.1 L231.3,147.8 L229.9,147.5 L228.4,147.3 L226.9,147.2 L225.4,147.1 L223.9,147.1 L222.4,147.1 M168.8,176.8 L168.1,177.9 L167.5,179.0 L166.9,180.1 L166.4,181.2 L165.9,182.4 L165.5,183.5 L165.1,184.6 L164.8,185.8 L164.5,186.9 L164.3,188.0 L164.2,189.2 L164.1,190.3 L164.1,191.4 L164.2,192.5 L164.3,193.7 L164.4,194.8 L164.6,195.9 L164.9,197.0 L165.3,198.2 L165.6,199.3 L166.1,200.4 L166.6,201.5 L167.1,202.6 L167.7,203.8 L168.4,204.9 L169.1,206.0 L169.9,207.1 L170.7,208.3 L171.5,209.4 L172.4,210.5 L173.4,211.6 L174.3,212.8 L175.4,213.9 L176.4,215.0 L177.5,216.2 L178.6,217.3 L179.8,218.5 L181.0,219.6 L182.2,220.8 L183.4,222.0 L184.7,223.1 L185.9,224.3 L187.2,225.5 L188.5,226.7 L189.8,227.9 L191.2,229.1 L192.5,230.3 L193.8,231.5 L195.2,232.7 L196.5,233.9 L197.8,235.1 L199.1,236.3 L200.5,237.6 L201.8,238.8 L203.0,240.0 L204.3,241.3 L205.6,242.5 L206.8,243.8 L208.0,245.0 L209.2,246.2 L210.3,247.5 L211.4,248.7 L212.5,249.9 L213.6,251.2 L214.6,252.4 L215.6,253.6 L216.5,254.8 L217.4,256.0 L218.3,257.2 L219.1,258.4 L219.8,259.6 L220.5,260.7 L221.2,261.9 L221.8,263.0 L222.4,264.1 L222.9,265.2 L223.3,266.3 L223.7,267.3 L224.1,268.4 L224.4,269.4 L224.6,270.4 L224.8,271.3 L224.9,272.2 L225.0,273.1 L225.0,274.0 L225.0,274.8 L224.9,275.6 L224.8,276.3 L224.6,277.0 L224.3,277.7 L224.1,278.4 L223.7,278.9 L223.3,279.5 L222.9,280.0 L222.4,280.5 L221.9,280.9 L221.4,281.2 L220.8,281.5 L220.1,281.8 L219.5,282.0 L218.8,282.2 L218.0,282.3 L217.3,282.4 L216.5,282.4 L215.7,282.3;M292.7,220.8 L292.7,220.5 L292.6,220.1 L292.5,219.6 L292.4,219.2 L292.2,218.6 L291.9,218.0 L291.7,217.4 L291.4,216.7 L291.1,216.0 L290.7,215.2 L290.3,214.4 L289.9,213.5 L289.5,212.6 L289.0,211.6 L288.5,210.6 L287.9,209.6 L287.4,208.5 L286.8,207.4 L286.2,206.2 L285.5,205.0 L284.8,203.8 L284.1,202.5 L283.4,201.2 L282.7,199.9 L281.9,198.6 L281.1,197.2 L280.3,195.8 L279.5,194.4 L278.7,193.0 L277.8,191.5 L276.9,190.1 L276.0,188.6 L275.1,187.2 L274.1,185.7 L273.1,184.2 L272.2,182.7 L271.2,181.3 L270.1,179.8 L269.1,178.3 L268.0,176.9 L267.0,175.4 L265.9,174.0 L264.8,172.6 L263.6,171.2 L262.5,169.9 L261.3,168.5 L260.2,167.2 L259.0,165.9 L257.8,164.6 L256.5,163.4 L255.3,162.2 L254.0,161.1 L252.8,160.0 L251.5,158.9 L250.2,157.8 L248.8,156.8 L247.5,155.9 L246.1,155.0 L244.8,154.1 L243.4,153.3 L242.0,152.5 L240.6,151.8 L239.1,151.2 L237.7,150.6 L236.2,150.0 L234.8,149.5 L233.3,149.0 L231.8,148.6 L230.3,148.3 L228.8,148.0 L227.3,147.8 L225.7,147.6 L224.2,147.5 L222.7,147.4 L221.1,147.4 L219.5,147.4 L218.0,147.5 L216.4,147.6 L214.8,147.8 M167.6,178.6 L166.9,179.8 L166.2,181.0 L165.7,182.2 L165.1,183.3 L164.6,184.5 L164.2,185.7 L163.8,186.9 L163.5,188.1 L163.2,189.2 L163.0,190.4 L162.9,191.6 L162.8,192.7 L162.7,193.9 L162.8,195.0 L162.9,196.1 L163.0,197.3 L163.2,198.4 L163.5,199.5 L163.8,200.6 L164.2,201.7 L164.6,202.8 L165.1,203.8 L165.7,204.9 L166.3,206.0 L166.9,207.0 L167.7,208.1 L168.4,209.1 L169.2,210.2 L170.1,211.2 L171.0,212.2 L172.0,213.3 L173.0,214.3 L174.1,215.3 L175.2,216.3 L176.3,217.3 L177.5,218.3 L178.7,219.4 L179.9,220.4 L181.2,221.4 L182.5,222.4 L183.9,223.4 L185.2,224.4 L186.6,225.4 L188.0,226.4 L189.5,227.4 L190.9,228.5 L192.4,229.5 L193.8,230.5 L195.3,231.6 L196.8,232.6 L198.3,233.6 L199.7,234.7 L201.2,235.7 L202.7,236.8 L204.2,237.8 L205.6,238.9 L207.1,240.0 L208.5,241.1 L209.9,242.1 L211.3,243.2 L212.7,244.3 L214.0,245.4 L215.4,246.5 L216.6,247.6 L217.9,248.7 L219.1,249.8 L220.3,250.9 L221.5,252.0 L222.6,253.1 L223.6,254.2 L224.6,255.3 L225.6,256.4 L226.5,257.5 L227.4,258.6 L228.2,259.7 L229.0,260.8 L229.7,261.8 L230.4,262.9 L231.0,263.9 L231.5,265.0 L232.0,266.0 L232.5,267.0 L232.9,268.0 L233.2,268.9 L233.4,269.9 L233.6,270.8 L233.8,271.7 L233.9,272.6 L233.9,273.5 L233.9,274.3 L233.8,275.1 L233.6,275.9 L233.4,276.6 L233.2,277.3 L232.8,278.0 L232.5,278.6 L232.1,279.2 L231.6,279.7 L231.1,280.3 L230.5,280.7 L229.9,281.2 L229.2,281.6 L228.5,281.9 L227.7,282.2 L227.0,282.4 L226.1,282.6 L225.3,282.8 L224.4,282.9 L223.5,283.0;M292.9,212.0 L292.8,211.5 L292.7,211.0 L292.5,210.4 L292.2,209.8 L292.0,209.2 L291.7,208.5 L291.3,207.7 L290.9,206.9 L290.5,206.1 L290.0,205.3 L289.5,204.4 L289.0,203.4 L288.4,202.4 L287.8,201.4 L287.2,200.4 L286.5,199.3 L285.8,198.1 L285.0,197.0 L284.3,195.8 L283.5,194.6 L282.6,193.4 L281.8,192.1 L280.9,190.9 L279.9,189.6 L279.0,188.3 L278.0,186.9 L277.0,185.6 L276.0,184.3 L275.0,182.9 L273.9,181.5 L272.8,180.2 L271.7,178.8 L270.5,177.5 L269.4,176.1 L268.2,174.8 L267.0,173.4 L265.7,172.1 L264.5,170.8 L263.2,169.5 L261.9,168.3 L260.6,167.0 L259.3,165.8 L258.0,164.6 L256.6,163.4 L255.3,162.3 L253.9,161.2 L252.5,160.1 L251.0,159.0 L249.6,158.0 L248.2,157.1 L246.7,156.1 L245.2,155.3 L243.7,154.4 L242.2,153.6 L240.7,152.9 L239.2,152.2 L237.7,151.5 L236.1,150.9 L234.6,150.4 L233.0,149.9 L231.5,149.5 L229.9,149.1 L228.3,148.8 L226.7,148.5 L225.1,148.2 L223.5,148.1 L221.9,148.0 L220.3,147.9 L218.7,147.9 L217.1,147.9 L215.5,148.1 L213.9,148.2 L212.3,148.4 L210.6,148.7 L209.0,149.0 L207.5,149.4 L205.9,149.8 M166.6,180.3 L165.9,181.5 L165.2,182.8 L164.6,184.0 L164.1,185.3 L163.6,186.6 L163.1,187.8 L162.8,189.1 L162.4,190.3 L162.2,191.5 L161.9,192.7 L161.8,194.0 L161.7,195.2 L161.6,196.3 L161.6,197.5 L161.7,198.7 L161.8,199.8 L162.0,201.0 L162.3,202.1 L162.6,203.2 L162.9,204.3 L163.4,205.4 L163.9,206.4 L164.4,207.5 L165.0,208.5 L165.6,209.6 L166.3,210.6 L167.1,211.6 L167.9,212.6 L168.8,213.5 L169.7,214.5 L170.7,215.4 L171.7,216.4 L172.8,217.3 L173.9,218.2 L175.0,219.1 L176.2,220.0 L177.5,220.9 L178.8,221.8 L180.1,222.6 L181.4,223.5 L182.8,224.4 L184.2,225.2 L185.7,226.1 L187.2,226.9 L188.7,227.8 L190.2,228.6 L191.7,229.5 L193.3,230.3 L194.9,231.2 L196.4,232.0 L198.0,232.9 L199.7,233.7 L201.3,234.6 L202.9,235.4 L204.5,236.3 L206.1,237.2 L207.7,238.1 L209.3,238.9 L210.9,239.8 L212.5,240.7 L214.0,241.6 L215.6,242.5 L217.1,243.4 L218.6,244.4 L220.0,245.3 L221.5,246.2 L222.9,247.2 L224.3,248.1 L225.6,249.1 L226.9,250.0 L228.2,251.0 L229.4,252.0 L230.6,253.0 L231.7,253.9 L232.8,254.9 L233.8,255.9 L234.8,256.9 L235.7,257.9 L236.6,258.9 L237.4,259.8 L238.2,260.8 L238.9,261.8 L239.5,262.8 L240.1,263.7 L240.6,264.7 L241.1,265.7 L241.5,266.6 L241.9,267.5 L242.1,268.4 L242.4,269.3 L242.5,270.2 L242.6,271.1 L242.6,272.0 L242.6,272.8 L242.5,273.6 L242.3,274.4 L242.1,275.1 L241.8,275.9 L241.5,276.6 L241.1,277.3 L240.6,277.9 L240.1,278.5 L239.6,279.1 L238.9,279.6 L238.3,280.1 L237.6,280.6 L236.8,281.0 L236.0,281.4 L235.1,281.8 L234.2,282.1 L233.3,282.3 L232.3,282.5 L231.3,282.7" dur="2.4s" calcMode="discrete" repeatCount="indefinite"/></path>
<line x1="231.7" y1="160.6" x2="218.3" y2="160.6" stroke="#2f855a" stroke-width="3" marker-end="url(#real_g)"/>
<line x1="208.5" y1="264.0" x2="241.5" y2="264.0" stroke="#2f855a" stroke-width="3" marker-end="url(#real_g)"/>
<line x1="168.7" y1="225.4" x2="188.9" y2="245.4" stroke="#2f855a" stroke-width="3" marker-end="url(#real_g)"/>
<line x1="261.1" y1="245.4" x2="281.3" y2="225.4" stroke="#2f855a" stroke-width="3" marker-end="url(#real_g)"/>
<line x1="225" y1="215" x2="225" y2="181.0" stroke="#444" stroke-width="1.5" stroke-dasharray="3,3"/>
<circle cx="225" cy="181.0" r="7" fill="#fff" stroke="#444" stroke-width="1.6"/><circle cx="225" cy="181.0" r="2.4" fill="#444"/>
<text x="149" y="149" text-anchor="end" font-size="11" fill="#444" stroke="#ffffff" stroke-width="4" paint-order="stroke">axis pokes out</text>
<text x="149" y="163" text-anchor="end" font-size="11" fill="#444" stroke="#ffffff" stroke-width="4" paint-order="stroke">half-way up ↘</text>
<line x1="225.0" y1="215.0" x2="321.0" y2="215.0" stroke="#6b46c1" stroke-width="5" marker-end="url(#real_p)"/>
<text x="323" y="203" text-anchor="middle" font-size="13" fill="#6b46c1" font-weight="bold" stroke="#ffffff" stroke-width="4" paint-order="stroke">smaller</text>
<text x="323" y="237" text-anchor="middle" font-size="13" fill="#6b46c1" font-weight="bold" stroke="#ffffff" stroke-width="4" paint-order="stroke">Magnus</text>
<line x1="40" y1="355" x2="410" y2="355" stroke="#e2e2e2"/>
<text x="225" y="380" text-anchor="middle" font-size="13" fill="#222" font-weight="bold">side view of the spin axis</text>
<circle cx="150" cy="478" r="14" fill="#f7f3ea" stroke="#555" stroke-width="1.5"/>
<line x1="80.0" y1="478.0" x2="350.0" y2="478.0" stroke="#999" stroke-width="1.5" stroke-dasharray="6,4" marker-end="url(#real_k)"/>
<text x="350" y="496" text-anchor="end" font-size="11" fill="#777">flight path → toward you</text>
<line x1="258.3" y1="415.5" x2="258.3" y2="478" stroke="#999" stroke-width="1" stroke-dasharray="2,3"/>
<line x1="150.0" y1="478.0" x2="258.3" y2="478.0" stroke="#2b6cb0" stroke-width="3.5" marker-end="url(#real_b)"/>
<line x1="150.0" y1="478.0" x2="150.0" y2="415.5" stroke="#6b46c1" stroke-width="3.5" marker-end="url(#real_p)"/>
<line x1="150" y1="415.5" x2="258.3" y2="415.5" stroke="#999" stroke-width="1" stroke-dasharray="2,3"/>
<line x1="150.0" y1="478.0" x2="258.3" y2="415.5" stroke="#444" stroke-width="2.5" marker-end="url(#real_k)"/>
<text x="266.25317547305485" y="419.5" text-anchor="start" font-size="12" fill="#444" font-weight="bold">spin axis</text>
<path d="M194,478 A44,44 0 0 0 188.1,456.0" fill="none" stroke="#333" stroke-width="1.3"/>
<text x="212" y="466" text-anchor="start" font-size="12" fill="#333" stroke="#ffffff" stroke-width="4" paint-order="stroke">α = 30°</text>
<text x="142" y="419.5" text-anchor="end" font-size="12" fill="#6b46c1" font-weight="bold">active</text>
<text x="142" y="433.5" text-anchor="end" font-size="12" fill="#6b46c1">ω sin α</text>
<text x="204.12658773652743" y="512" text-anchor="middle" font-size="12" fill="#2b6cb0" font-weight="bold">gyro  ω cos α</text>
<text x="225" y="540" text-anchor="middle" font-size="13" fill="#2f855a">most of the spin just swirls the air → no push</text>
<text x="225" y="560" text-anchor="middle" font-size="13" fill="#333">only the active part (sin 30° = ½) pushes</text>
</svg>
"""

# ╔═╡ f94cc4ef-e6bf-4298-b961-400b9bfc3c89
md"""
## Effective spin is NOT linearly proportional to force
"""

# ╔═╡ bbe1ec51-2b93-4fb7-808a-b860f6338ccb
let
    # Pitch settings
    speed_mph = 93
    spin_rpm  = 2400
    radius_m  = 0.0369

    # Spin parameter at 100% efficiency
    v  = speed_mph * 0.44704
    w  = spin_rpm * 2 * pi / 60
    S0 = radius_m * w / v

    # Smooth lift coefficient
    CL(S) = S / (0.4 + 2.32 * S)

    eff   = range(0, 1, length = 201)
    force = CL.(eff .* S0) ./ CL(S0) .* 100
    half  = CL(0.5 * S0) / CL(S0) * 100

    p = plot(eff .* 100, force, lw = 2.5, label = "Actual force (curve)",
             xlabel = "Spin efficiency (%)", ylabel = "% of full-efficiency force",
             title = "Movement force vs. spin efficiency (93 mph, 2400 rpm)",
             xlims = (0, 100), ylims = (0, 105), legend = :topleft, size = (700, 450))
    plot!(p, eff .* 100, eff .* 100, ls = :dash, color = :gray, label = "If force were proportional")
    scatter!(p, [50], [half], label = "")
    annotate!(p, 64, half - 12, text("50% efficiency: " * string(round(Int, half)) * "% force", 9))
    p
end

# ╔═╡ 89a080a1-fe9d-4f53-9fa0-ee44139d6890
md"""
The physics are known. The Navier–Stokes equations describe air flowing around a baseball, and nobody doubts they're correct

However, air at baseball speeds turns turbulent: it forms tiny swirls inside bigger swirls, all interacting. Where the air lets go of the ball depends on those swirls, the spin, and exactly where the seams pass. No pen-and-paper method handles that so people simulate and approximate.
"""


# ╔═╡ aca06752-ddc3-4f71-96a9-eceba1142e29
md"""
## 🌀 Gravity turns gyro spin into active spin

> 🤔 **Predict:** a pure gyro slider (0% spin efficiency) still moves about 2 in. Where does that come from?

The spin axis stays **fixed in space** (gyroscopic stability), but gravity **bends the path downward**. So the angle ``\alpha`` between the axis and the velocity grows from 0, and the spin efficiency ``\sin\alpha`` grows with it.

"""

# ╔═╡ e2f69153-9c53-425b-92d1-69e747d782f8
let
	# 86 mph pure gyro slider: spin axis = initial direction of travel, fixed in space
	mph_, ft_ = 0.44704, 0.3048
	m, r, rho, CD = 0.145, 0.0366, 1.2, 0.35
	K = rho * pi * r^2 / (2 * m)
	rel   = [-1.8, 54.0, 6.0] .* ft_            # release (x right, y toward pitcher, z up)
	plate = 17 / 12 * ft_                       # front of home plate
	aim = [0.0, plate, 2.5 * ft_] .- rel
	aim = aim ./ sqrt(sum(aim .^ 2))
	w_hat = copy(aim)                           # gyro spin axis
	p, v = copy(rel), 86 * mph_ .* aim
	t, dt = 0.0, 2e-4
	ts, effs = [0.0], [0.0]
	while p[2] > plate
		s = sqrt(sum(v .^ 2))
		a = [0.0, 0.0, -9.81] .- K * CD * s .* v   # gravity + drag
		v = v .+ a .* dt
		p = p .+ v .* dt
		t += dt
		ca = clamp(sum(w_hat .* v) / sqrt(sum(v .^ 2)), -1, 1)
		push!(ts, t); push!(effs, 100 * sqrt(1 - ca^2))
	end
	T, E = ts[end], effs[end]
	ang = asind(E / 100)

	# draw
	W, H, L, R, Tp, B = 640, 300, 60, 20, 20, 50
	X(x) = L + (W - L - R) * x / 0.45
	Y(e) = H - B - (H - Tp - B) * e / 15
	f1(x) = string(round(x, digits = 1))
	idx = [1:20:length(ts); length(ts)]
	pts = join([f1(X(ts[i])) * "," * f1(Y(effs[i])) for i in idx], " ")
	grid = join(["<line x1='$L' x2='$(W-R)' y1='$(Y(e))' y2='$(Y(e))' stroke='#8884'/><text x='$(L-8)' y='$(Y(e)+4)' text-anchor='end' font-size='12' fill='currentColor'>$e%</text>" for e in (0, 5, 10, 15)])
	xt = join(["<text x='$(X(x))' y='$(H-B+18)' text-anchor='middle' font-size='12' fill='currentColor'>$x</text>" for x in (0.0, 0.1, 0.2, 0.3, 0.4)])
	label = "at the plate: $(round(Int, E))% efficiency ($(round(ang, digits = 1))°)"
	mid = (Tp + H - B) / 2
	HTML("""
	<svg viewBox='0 0 $W $H' style='width:100%; max-width:$(W)px; font-family:system-ui,sans-serif'>
	$grid $xt
	<polyline points='$pts' fill='none' stroke='#4C8DF6' stroke-width='3'/>
	<circle cx='$(X(T))' cy='$(Y(E))' r='5' fill='#4C8DF6'/>
	<text x='$(X(T)-8)' y='$(Y(E)-12)' text-anchor='end' font-size='13' fill='currentColor'>$label</text>
	<text x='$((L+W-R)/2)' y='$(H-12)' text-anchor='middle' font-size='13' fill='currentColor'>time since release (s)</text>
	<text x='16' y='$mid' text-anchor='middle' font-size='13' fill='currentColor' transform='rotate(-90 16 $mid)'>spin efficiency</text>
	</svg>
	""")
end

# ╔═╡ ccc6908f-0b36-4f7f-933d-e823d6c324b9
md"""
## 🏈 Why a football's nose follows its path, but a baseball's spin axis doesn't

> 🤔 **Predict:** a quarterback throws a perfect spiral at **30° up**. It's caught coming down at **30° down**. If there was no spiral, where would the nose point at the catch?
"""

# ╔═╡ 6fc10cef-2227-4e72-91e7-202c796a648c
fb = let
	# Price, Moss & Gay, Am. J. Phys. 88, 704 (2020): tight spiral pass
	v0_mag, launch = 27.4, 30.0           # m/s, degrees
	I_long, I_trans = 1.94e-3, 3.21e-3    # kg m^2: about the long axis, about a sideways axis
	w_spin   = 62.8                       # rad/s (600 rpm)
	tau_star = 0.308                      # N m: strength of the air torque
	g  = [0.0, 0.0, -9.81]                # x forward, y sideways, z up
	v0 = v0_mag .* [cosd(launch), 0.0, sind(launch)]
	T  = 2 * v0[3] / 9.81                 # flight time (no drag, as in the paper)
	vel(t) = v0 .+ g .* t
	pos(t) = v0 .* t .+ 0.5 .* g .* t^2
	unit(a) = a ./ norm(a)

	# state y = [s; L]   s = nose direction, L = angular momentum
	#   dL/dt = tau_star * (vhat x s)    air torque
	#   ds/dt = (L x s) / I_trans        the axis turns about L
	function rhs(t, y, tq)
		s, L = y[1:3], y[4:6]
		vcat(cross(L, s) ./ I_trans, tq .* cross(unit(vel(t)), s))
	end

	function simulate(tq; dt = 1e-4)
		s0 = unit(v0)                     # perfect spiral: nose along the launch direction
		y  = vcat(s0, I_long * w_spin .* s0)
		ts, S = [0.0], [copy(s0)]
		t = 0.0
		while t < T
			k1 = rhs(t, y, tq)
			k2 = rhs(t + dt/2, y .+ dt/2 .* k1, tq)
			k3 = rhs(t + dt/2, y .+ dt/2 .* k2, tq)
			k4 = rhs(t + dt, y .+ dt .* k3, tq)
			y = y .+ dt/6 .* (k1 .+ 2 .* k2 .+ 2 .* k3 .+ k4)
			y[1:3] = unit(y[1:3])
			t += dt
			push!(ts, t); push!(S, y[1:3])
		end
		(t = ts, s = S)
	end

	(torque = simulate(tau_star), free = simulate(0.0), vel = vel, pos = pos, T = T)
end

# ╔═╡ eef3eba3-24dd-4b29-90a6-242fc4f6b5bd
let
	function panel(sim, ttl, col)
		tt = range(0, fb.T, length = 200)
		p = plot([fb.pos(t)[1] for t in tt], [fb.pos(t)[3] for t in tt], color = :gray, ls = :dash,
		         label = "", aspect_ratio = :equal, title = ttl, xlabel = "distance (m)",
		         ylabel = "height (m)", xlims = (-4, 72), ylims = (-4, 15))
		for tk in range(0, fb.T, length = 9)
			i = argmin(abs.(sim.t .- tk))
			c, h = fb.pos(sim.t[i]), 3.0 .* sim.s[i]      # ball drawn much bigger than real size
			plot!(p, [c[1] - h[1], c[1] + h[1]], [c[3] - h[3], c[3] + h[3]], lw = 7, color = col, label = "")
			scatter!(p, [c[1] + h[1]], [c[3] + h[3]], color = :black, ms = 3, label = "")   # nose
		end
		p
	end
	plot(panel(fb.free, "No torque: axis stays fixed (like a baseball)", :orange),
	     panel(fb.torque, "With air torque: nose follows the path (football)", :royalblue),
	     layout = (2, 1), size = (800, 520))
end

# ╔═╡ 8018766d-445a-4266-b408-f21339628473
md"""
Precession: The football's shape lets the air twist it, and its spin turns that twist into a slow circling of the axis instead of a tumble.
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"

[compat]
Plots = "~1.41.7"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.1"
manifest_format = "2.1"
project_hash = "80574f6af4ba3ce2b5c4f5c332d5b98410d1507d"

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
git-tree-sha1 = "b10d0b65641d57b8b4d5e234446582de5047050d"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.11.5"

[[deps.ColorVectorSpace]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Requires", "Statistics", "TensorCore"]
git-tree-sha1 = "a1f44953f2382ebb937d60dafbe2deea4bd23249"
registries = "General"
uuid = "c3611d14-8923-5661-9e6a-0046d554d3a4"
version = "0.10.0"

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
git-tree-sha1 = "7bd13840b4148949e290748071bbe6826b3eabcd"
registries = "General"
uuid = "c87230d0-a227-11e9-1b43-d7ebe4e7570a"
version = "0.4.6"

[[deps.FFMPEG_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "JLLWrappers", "LAME_jll", "Libdl", "Ogg_jll", "OpenSSL_jll", "Opus_jll", "PCRE2_jll", "Zlib_jll", "libaom_jll", "libass_jll", "libfdk_aac_jll", "libva_jll", "libvorbis_jll", "x264_jll", "x265_jll"]
git-tree-sha1 = "e3c081ec777297fb8fc433012d15a6eaf806b4d2"
registries = "General"
uuid = "b22a6f82-2f65-5046-a5b2-351ab43fb4e5"
version = "9.0.1+0"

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
git-tree-sha1 = "4657a834b01ce00f2b94546095c4350617b9af2c"
registries = "General"
uuid = "682c06a0-de6a-54ab-a142-c8b1cf79cde6"
version = "1.10.0"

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
version = "1.11.104+0"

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
# ╟─d10102f1-8a48-4a8a-84f4-6bca441ef6e1
# ╟─5d142b34-eda8-11f1-8559-bb2bc0f59ea6
# ╟─42771b21-103d-4041-859a-35bd021954bd
# ╟─edb89ca2-3ee6-4958-999c-c0d86a8e88aa
# ╟─8b5511d7-2556-4e02-a2ed-682e22baa57b
# ╟─d62b96a2-46b5-4256-b12a-c881ed74e0f7
# ╟─6e0397b9-63bc-4cd4-b42d-6805c6013f62
# ╟─e9ffb0a7-fddd-43c1-984c-79946c4ce80f
# ╟─6738a0a1-c1d7-4bde-90a8-b24a982aa4e1
# ╟─e1cb842e-0589-43d4-a68a-3b9d03f39829
# ╟─001fcbb9-8781-4ff5-8e70-12114697290d
# ╟─f94cc4ef-e6bf-4298-b961-400b9bfc3c89
# ╟─bbe1ec51-2b93-4fb7-808a-b860f6338ccb
# ╟─89a080a1-fe9d-4f53-9fa0-ee44139d6890
# ╟─aca06752-ddc3-4f71-96a9-eceba1142e29
# ╟─e2f69153-9c53-425b-92d1-69e747d782f8
# ╠═1a5999c1-ac31-4016-8f84-1fd3fc0510d2
# ╟─ccc6908f-0b36-4f7f-933d-e823d6c324b9
# ╟─6fc10cef-2227-4e72-91e7-202c796a648c
# ╟─eef3eba3-24dd-4b29-90a6-242fc4f6b5bd
# ╟─8018766d-445a-4266-b408-f21339628473
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
