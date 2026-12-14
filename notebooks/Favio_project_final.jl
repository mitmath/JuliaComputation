### A Pluto.jl notebook ###
# v1.0.4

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

# ╔═╡ 8133becf-ba10-4326-b8cd-f0f969233d4d
using DifferentialEquations, Plots, PlutoUI

# ╔═╡ 8bdc1f80-cb2a-11f1-a097-b1d10cb7a20f
md"""
# Kepler Harmony to Chaos
### Orbital Mechanics & the Restricted 3-Body Problem

**Goal:** Explore Kepler's Third Law in a predictable two-body system, then apply non-dimensionalization and numerical differential equations to simplify and explore the chaotic dynamics of the **Circular Restricted 3-Body Problem (CR3BP)**

Before tackling the chaotic 3-body problem, we need a baseline understanding of a stable 2-body system. This interactive plot demonstrates Kepler's Third Law and the geometry of orbits. 

Notice how increasing the **eccentricity** stretches the orbit into an ellipse, while changing the **semi-major axis** (radius a in AU) impacts the total orbital period (P in Years).

Note: 1 AU = 93 million miles
"""

# ╔═╡ 5ce51b77-a248-4d74-8b6f-cedd14625629
@bind e Slider(0.0:0.05:0.95, default=0.0, show_value=true)

# ╔═╡ 5c658517-ce1e-4781-b6d4-ce132f3d3d80
@bind a Slider(0.5:0.1:5.0, default=2.0, show_value=true)

# ╔═╡ d09b439f-842f-4c70-afd5-03036f00121b
begin
    #Gravatational constant GM = 1 for simplicity.
    period = sqrt(a^3) 
    
    #Generate points
    θ = range(0, 2π, length=500)
    r = (a * (1 - e^2)) ./ (1 .+ e .* cos.(θ))
    x = r .* cos.(θ)
    y = r .* sin.(θ)

    limit = max(6, a*(1+e) * 1.1)
    #Plotting
    plt = plot(
        x, y, 
        label="Satellite Orbit", 
        aspect_ratio=:equal,
        size=(500, 500),
        formatter = v -> replace(string(isinteger(v) ? Int(v) : v), "-" => ""),
        title="Orbital Period: $(round(period, digits=2)) (Years)",
        xlabel="Radius (AU)", 
        ylabel="Radius (AU)",
        linewidth=2, 
        color=:blue, 
        grid=true,
        legend=false,
        xlims=(-limit, limit), 
        ylims=(-limit, limit)
    )
               
    #Plot (0,0)
    scatter!(plt, [0], [0], label="Primary Mass", color=:orange, markersize=8)
    
    plt
end

# ╔═╡ 78308be0-a8bd-4c65-8f0b-99a036f495c4
md"""
Orbital eccentricity does not affect Kepler's Third Law (P² = a³) because the total orbital energy of a planet depends strictly on the semi-major axis and not the shape of the orbit.
"""

# ╔═╡ ac847028-a5c3-41aa-bf20-e1cdd3cc1834
md"""
### 1. The 2-Body Baseline

#### Where does ``P^2 = a^3`` actually come from?
Kepler noticed that a planet's orbital period squared (``P^2``) is proportional to its average distance cubed (``a^3``). Decades later, Isaac Newton proved it by equaling gravitational pull (``F_g = \frac{GMm}{r^2}``) with centripetal force (``F_c = \frac{mv^2}{r}``), yielding the full physical law:

**1. Equate Gravitational Pull and Centripetal Force:**
By substituting velocity ``v`` with angular frequency (``v = \frac{2\pi r}{P}``), we can rewrite centripetal force as ``F_c = \frac{4\pi^2 m r}{P^2}``. Equating this to gravity gives:

```math
\frac{G M m}{r^2} = \frac{4\pi^2 m r}{P^2}
```

**2. Isolate Period Squared (``P^2``):**
Canceling the satellite's mass ``m`` from both sides and replacing radius ``r`` with semi-major axis ``a`` yields the full physical law:

```math
P^2 = \left( \frac{4\pi^2}{G(M + m)} \right) a^3
```

**3. Scale Units (AU and Years):**
When measuring distance ``a`` in AU, period ``P`` in years, and primary mass ``M`` in Solar masses (``M_\odot``), Earth's orbit (``a = 1``, ``P = 1``, ``M = 1``) forces the constant factor ``\frac{4\pi^2}{G(M+m)}`` to equal **1**:

```math
1^2 = \text{(z)} \cdot 1^3
```

Because the unit system absorbs all constants, Kepler's Third Law simplifies directly to:

```math
P^2 = a^3
```

---

#### Eccentricity Doesn't Change Orbital Period
We can observe that the orbital period stays constant through the conservservation of energy by summing kinetic energy (``K``) and gravitational potential energy (``U``):

```math
E = K + U = \frac{1}{2}mv^2 - \frac{GMm}{r}
```

Setting the two energy expressions equal and canceling the satellite's mass ``m`` yields the **Vis-Viva Equation** for orbital speed at any distance ``r``:

```math
\frac{1}{2}mv^2 - \frac{GMm}{r} = -\frac{GMm}{2a} \implies v^2 = GM\left(\frac{2}{r} - \frac{1}{a}\right)
```

**(``P``) Stays Constant:**
* When the satellite is closest to the primary mass, ``r`` is small and ``\frac{2}{r}`` is large, so it whips around rapidly. When it is farther out, ``\frac{2}{r}`` drops and it slows down.
* Because the satellite spends most of period in the outer reaches of the ellipse (Kepler's Second Law), the extra time spent moving slowly near the far side exactly sums with the time spent during the semi-minor axis phase and faster closer pass, which leaves ``P = \sqrt{a^3}`` and thus, ``P`` independent of eccentricity.
"""

# ╔═╡ 1760114f-121b-4d46-9a76-66cc43804521
@bind kepler_copy PlutoUI.combine() do Child
    md"""
    **Semi-major axis ($a$):** $(Child(:a, Slider(0.5:0.1:5.0, default=1.0, show_value=true)))
    
    **Eccentricity ($e$):** $(Child(:e, Slider(0.0:0.05:0.95, default=0.0, show_value=true)))
    """
end

# ╔═╡ 081281ea-a07b-446b-b4ba-be3705685660
let
    # Pull from the new sliders into local 'a' and 'e'
    a = kepler_copy.a
    e = kepler_copy.e

    #Gravatational constant GM = 1 for simplicity.
    period = sqrt(a^3) 
    
    #Generate points
    θ = range(0, 2π, length=500)
    r = (a * (1 - e^2)) ./ (1 .+ e .* cos.(θ))
    x = r .* cos.(θ)
    y = r .* sin.(θ)

    limit = max(6, a*(1+e) * 1.1)
    #Plotting
    plt = plot(
        x, y, 
        label="Satellite Orbit", 
        aspect_ratio=:equal,
        size=(500, 500),
        formatter = v -> replace(string(isinteger(v) ? Int(v) : v), "-" => ""),
        title="Orbital Period: $(round(period, digits=2)) (Years)",
        xlabel="Radius (AU)", 
        ylabel="Radius (AU)",
        linewidth=2, 
        color=:blue, 
        grid=true,
        legend=false,
        xlims=(-limit, limit), 
        ylims=(-limit, limit)
    )
               
    #Plot (0,0)
    scatter!(plt, [0], [0], label="Primary Mass", color=:orange, markersize=8)
    
    plt
end

# ╔═╡ 032c7727-89f9-4a11-b448-555d011ab5f7
md"""
## 2. The Circular Restricted 3-Body Problem (CR3BP)

In the late 19th century, **Henri Poincaré** proved that once a third gravitational mass is added, **no general algebraic formula exists** to solve the system. It becomes non-integrable and fundamentally **chaotic**.

To model a satellite navigating between Earth and the Moon, we use the **Restricted 3-Body Problem**:
1. **Two Primaries ($M_1$ Earth, $M_2$ Moon):** Large masses that revolve around their mutual center of mass in circular orbits.
2. **Third Body Satellite:** Negligible mass: It feels gravity from Earth and Moon, but doesn't exert enough gravity to pull Earth or Moon off course.
"""

# ╔═╡ 89cd9de5-7014-480b-807a-c67ec0df827e
md"""
### Dimensional Gravity
Before switching to a spinning frame or dimensionless units, the satellite at $(x, y)$ simply feels two Newtonian gravitational pulls. One from the Earth ($M_1$) at $(x_1, 0)$ and one from the Moon ($M_2$) at $(x_2, 0)$. Writing each pull as its inverse-square magnitude ($\frac{GM}{r^2}$) multiplied by its unit direction vector ($\frac{\mathbf{r} - \mathbf{r}_i}{r_i}$):

$$\mathbf{a}_{\text{grav}} = -\frac{G M_1}{r_1^2}\left(\frac{\mathbf{r} - \mathbf{r}_1}{r_1}\right) - \frac{G M_2}{r_2^2}\left(\frac{\mathbf{r} - \mathbf{r}_2}{r_2}\right)$$

Splitting this vector into $x$ and $y$ components gives the raw dimensional gravitational accelerations

where $r_1 = \sqrt{(x + \mu)^2 + y^2}$ and $r_2 = \sqrt{(x - 1 + \mu)^2 + y^2}$ are the satellite's instantaneous distances to Earth and the Moon.
"""

# ╔═╡ 0c200f65-733a-4ec3-a1c6-d7d4ec7c0414
md"""
### Rotating Reference Frame

To simplify the math, we look at the system from a rotating reference frame, a coordinate grid that spins with the Earth and Moon. In this frame, **Earth and Moon stay permanently fixed on the x-axis.**

Because our map is spinning counterclockwise (CCW), Newton's laws require us to add two "fictitious" forces: **Centrifugal Force** (pushing outward +x) and **Coriolis Force** (curving moving paths with true +y) in a CCW spin.

Here are the equations of motion governing the satellite's acceleration ($\ddot{x}, \ddot{y}$):

$$\ddot{x} = \underbrace{2\dot{y}}_{\text{Coriolis}} + \underbrace{x}_{\text{Centrifugal}} - \underbrace{\frac{(1-\mu)(x + \mu)}{r_1^3}}_{\text{Earth's Gravity}} - \underbrace{\frac{\mu(x - 1 + \mu)}{r_2^3}}_{\text{Moon's Gravity}}$$

$$\ddot{y} = \underbrace{-2\dot{x}}_{\text{Coriolis}} + \underbrace{y}_{\text{Centrifugal}} - \underbrace{\frac{(1-\mu)y}{r_1^3}}_{\text{Earth's Gravity}} - \underbrace{\frac{\mu y}{r_2^3}}_{\text{Moon's Gravity}}$$


*   **$\mu$ (Mass Ratio):** $\mu = \frac{M_2}{M_1 + M_2} \approx 0.01215$ for the Earth-Moon system from center of mass origin.
*   **Gravity Terms ($r_1, r_2$):** Standard inverse-square pull toward Earth ($r_1$) and Moon ($r_2$).
*   **Centrifugal Terms ($+x, +y$):** The outward force caused by being on a spinning coordinate system.
*   **Coriolis Terms ($2\dot{y}, -2\dot{x}$):** Curving forces that act on velocity ($\dot{x}, \dot{y}$). As the satellite moves across the spinning map, its path appears to bend naturally.
"""

# ╔═╡ 56f68df1-1092-4868-8338-69232230c0e3
p_3body_setup = let
    # Mass ratio for Earth-Moon system
    μ_val = 0.01215

    # Initial Satellite Position [x, y]
    sat_pos = [0.2, 0.0]

    # Empty Rotating Frame Grid
    plt = plot(
        aspect_ratio=:equal,
        title="Restricted 3-Body Rotating Frame",
        xlabel="X Rotating Frame",
        ylabel="Y Rotating Frame",
        xlims=(-1.2, 1.8),
        ylims=(-1.2, 1.2),
        grid=true
    )

    # Fixed Primary Bodies
    scatter!(plt, [-μ_val], [0], ms=9, color=:blue, label="Earth")
    scatter!(plt, [1 - μ_val], [0], ms=5, color=:gray, label="Moon")

    # Satellite Position (t = 0)
    scatter!(plt, [sat_pos[1]], [sat_pos[2]], ms=7, color=:green, marker=:star, label="Satellite (t=0)")

    plt
end

# ╔═╡ 6a18d1c3-bf9d-401e-9af5-777459408f4e
md"""
## Simulate

### Dimensions to units

To make orbital mechanics equations general enough to work for any system, astrophysicists uses non-dimensional units. Here is how to translate the simulation numbers into real-world units for the Earth-Moon system:

---

#### Distance Scale: Distance Units (DU)
The unit of length is defined as the average distance between Earth and the Moon:
$1 \text{ DU} = 384,400 \text{ km}$
* **Launch Position ($x = 0.2$):** $0.2 \times 384,400 \text{ km} = 76,880 \text{ km}$ from the Earth-Moon system's center of mass.

#### Time Scale: Time Units (TU)
Time is scaled so that the Moon takes $2\pi$ time units to complete one full $360^\circ$ orbit ($27.32 \text{ days}$):
* $1 \text{ TU} = \frac{27.32 \text{ days}}{2\pi} \approx 4.35 \text{ days}$ ($\approx 375,690 \text{ seconds}$)
* **Simulation Duration ($t = 10.0$):** $10 \times 4.35 \text{ days} = 43.5 \text{ days}$ of total simulated flight time.

#### Speed Scale: Velocity Units (VU)
Velocity is distance divided by time ($\text{DU} / \text{TU}$):
* $1 \text{ VU} = \frac{384,400 \text{ km}}{375,690 \text{ s}} \approx 1.023 \text{ km/s}$

---

Because $1 \text{ VU} \approx 1 \text{ km/s}$, **a unit on the $v_y$ slider corresponds almost 1-to-1 with kilometers per second**:
* **At $v_y = 2.50$:** The satellite launches vertically at $\approx 2.56 \text{ km/s}$.
* **Sensitivity:** Moving the slider by just $0.01$ represents a velocity shift of only $10 \text{ m/s}$ ($0.01 \text{ km/s}$). This tiny change completely alters the trajectory from a tight Earth loop into a chaotic Moon slingshot!

The slider below adjusts the satellite's initial vertical speed ($v_y$) as it leaves Earth's orbit toward the Moon.
"""

# ╔═╡ f3d6fb56-8931-47be-913c-7bff0b49ce79
@bind vy_val Slider(2.45:0.01:2.65, default=2.50, show_value=true)

# ╔═╡ a6454582-5c1d-4468-be36-ea8c87b30b36
begin
    # Mass ratio for Earth-Moon system
    μ_val = 0.01215

    # CR3BP System Dynamics in Rotating Frame
    function cr3bp!(du, u, p, t)
        x, y, vx, vy = u
        μ = p
        
        r1 = sqrt((x + μ)^2 + y^2)
        r2 = sqrt((x - 1 + μ)^2 + y^2)

        du[1] = vx
        du[2] = vy
        du[3] = 2*vy + x - (1 - μ)*(x + μ)/(r1^3) - μ*(x - 1 + μ)/(r2^3)
        du[4] = -2*vx + y - (1 - μ)*y/(r1^3) - μ*y/(r2^3)
    end

    # Initial Condition [x, y, vx, vy]
    u0 = [0.2, 0.0, 0.0, vy_val]
    tspan = (0.0, 10.0)

    # Solve the ODE system
    prob = ODEProblem(cr3bp!, u0, tspan, μ_val)
    sol = solve(prob, Vern7(), reltol=1e-8, abstol=1e-8)

    # Plot trajectory line
    p_3body = plot(
        sol, idxs=(1, 2), 
        label="Flight Path", 
        lw=1.8, 
        color=:crimson,
        aspect_ratio=:equal, 
        title="Restricted 3-Body Orbit (v_y = $vy_val)",
        xlabel="X Rotating Frame", 
        ylabel="Y Rotating Frame", 
        xlims=(-1.2, 1.8), 
        ylims=(-1.2, 1.2),
        grid=true
    )

    # Fixed Primary Bodies
    scatter!(p_3body, [-μ_val], [0], ms=9, color=:blue, label="Earth")
    scatter!(p_3body, [1 - μ_val], [0], ms=5, color=:gray, label="Moon")

    # Satellite Start Marker (t = 0)
    scatter!(p_3body, [u0[1]], [u0[2]], ms=7, color=:green, marker=:star, label="Satellite Start (t=0)")

    # Satellite End Marker (t = 10)
    scatter!(p_3body, [sol.u[end][1]], [sol.u[end][2]], ms=6, color=:purple, label="Satellite Position (t=10)")

    p_3body
end

# ╔═╡ e3185dda-057f-49a5-9ec3-6dbe056f3a12
md"""
## What to Notice in the Plot

1. **At ``v_y = 2.50``:** The satellite remains bound in Earth's gravitational neighborhood, completing a wide, predictable loop.
2. **At ``v_y = 2.53``:** A tiny speed increase ($1.2\%$) allows the satellite to reach the Moon's sphere of influence. The Moon's gravity catches it, slingshotting it into deep space ($x > 1.3$).
3. **Conclusion:** This extreme sensitivity shows the chaotic physical system.
"""

# ╔═╡ bfcfcc44-13ad-48ab-97be-2c76baf8f346
md"""
### Effective Potential & Lagrange Points

Grouping all position-dependent terms in the rotating-frame equations centrifugal acceleration plus Earth's and the Moon's gravity defines the **Effective Potential** $U_{\text{eff}}(x, y)$:

$$U_{\text{eff}}(x, y) = -\frac{1}{2}(x^2 + y^2) - \frac{1-\mu}{r_1} - \frac{\mu}{r_2}$$

Rewriting the equations of motion in terms of $U_{\text{eff}}$ shows that acceleration (minus Coriolis) is simply the downhill gradient of this energy surface:

$$\ddot{x} - 2\dot{y} = -\frac{\partial U_{\text{eff}}}{\partial x}, \qquad \ddot{y} + 2\dot{x} = -\frac{\partial U_{\text{eff}}}{\partial y}$$

To find equilibrium parking spots where a satellite remains stationary ($\dot{x} = \dot{y} = 0$ and $\ddot{x} = \ddot{y} = 0$), the Coriolis terms vanish and both partial derivatives must equal zero simultaneously:

$$\frac{\partial U_{\text{eff}}}{\partial x} = -x + \frac{(1-\mu)(x + \mu)}{r_1^3} + \frac{\mu(x - 1 + \mu)}{r_2^3} = 0$$

$$\frac{\partial U_{\text{eff}}}{\partial y} = -y + \frac{(1-\mu)y}{r_1^3} + \frac{\mu y}{r_2^3} = 0$$

Solving both equations together yields the **5 Lagrange points**:

| Lagrange Points | $x$-Slice ($\partial U_{\text{eff}}/\partial x = 0$) | $y$-Slice ($\partial U_{\text{eff}}/\partial y = 0$) | 3D Landscape Shape |
| :--- | :--- | :--- | :--- |
| **$L_1, L_2, L_3$** | Local Max (ridge peak) | Local Min (valley floor) | **Saddle Point** (unstable pass) |
| **$L_4, L_5$** | Local Max (hilltop) | Local Max (hilltop) | **True Peak** (Coriolis-stabilized) |
"""

# ╔═╡ eb7ecf2b-ff46-4b66-ba4c-2c3c50eb98fc
html"""
<style>
  body {
    background-color: #060811 !important;
    background-image: 
      /*Sun*/
      radial-gradient(circle at 89% 22%, 
        #ffffff 0px, 
        #fef08a 10px, 
        #facc15 22px, 
        rgba(249, 115, 22, 0.55) 42px, 
        rgba(234, 88, 12, 0.18) 85px, 
        rgba(0, 0, 0, 0) 150px),
      
      /*starry background*/
      radial-gradient(1.5px 1.5px at 20px 30px, #ffffff, rgba(0,0,0,0)),
      radial-gradient(1px 1px at 80px 120px, #cbd5e1, rgba(0,0,0,0)),
      radial-gradient(2px 2px at 160px 50px, #e0f2fe, rgba(0,0,0,0)),
      radial-gradient(1px 1px at 230px 190px, #ffffff, rgba(0,0,0,0)),
      radial-gradient(1.5px 1.5px at 310px 90px, #fef08a, rgba(0,0,0,0));
    background-repeat: no-repeat, repeat, repeat, repeat, repeat, repeat;
    background-size: 100% 100%, 350px 250px, 350px 250px, 350px 250px, 350px 250px, 350px 250px;
    background-attachment: fixed;
  }

  /*hide*/
  .space-fx {
    position: fixed;
    inset: 0;
    pointer-events: none;
    overflow: hidden;
    z-index: -1 !important;
  }

  /*solar flare*/
  .sun-flare {
    position: absolute;
    left: 89%;
    top: 22%;
    width: 190px;
    height: 190px;
    transform: translate(-50%, -50%);
    background:
      linear-gradient(90deg, transparent 0%, rgba(254, 240, 138, 0.5) 50%, transparent 100%) center / 100% 2px no-repeat,
      linear-gradient(0deg, transparent 0%, rgba(254, 240, 138, 0.5) 50%, transparent 100%) center / 2px 100% no-repeat;
    animation: pulseSun 6s ease-in-out infinite;
  }

  @keyframes pulseSun {
    0%, 100% { opacity: 0.65; transform: translate(-50%, -50%) scale(0.96); }
    50%      { opacity: 1;    transform: translate(-50%, -50%) scale(1.06); }
  }

  /*Earth*/
  .earth-planet {
    position: absolute;
    left: 70%;
    bottom: 15%;
    width: 170px;
    height: 170px;
    border-radius: 50%;
    background:
      /*day or night terminator effect*/
      radial-gradient(circle at 75% 25%, rgba(255,255,255,0.12) 0%, rgba(2,6,23,0.15) 48%, rgba(2,6,23,0.92) 78%, #02040a 100%),
      /*clouds*/
      radial-gradient(ellipse 55px 14px at 58% 32%, rgba(255,255,255,0.55), transparent 70%),
      radial-gradient(ellipse 45px 10px at 72% 52%, rgba(255,255,255,0.45), transparent 70%),
      radial-gradient(ellipse 40px 12px at 42% 62%, rgba(255,255,255,0.3), transparent 70%),
      /* Stylized continents */
      radial-gradient(circle 28px at 64% 38%, #22c55e 0%, #15803d 65%, transparent 72%),
      radial-gradient(circle 22px at 74% 58%, #16a34a 0%, #166534 65%, transparent 72%),
      radial-gradient(circle 24px at 46% 48%, #15803d 0%, #14532d 65%, transparent 72%),
      /* Deep ocean base */
      radial-gradient(circle at 70% 30%, #38bdf8 0%, #0284c7 45%, #1e3a8a 85%, #0f172a 100%);
    /*atmospheric glow*/
    box-shadow:
      inset -18px 14px 32px rgba(2, 6, 23, 0.92),
      inset 4px -4px 14px rgba(125, 211, 252, 0.65),
      6px -6px 26px rgba(56, 189, 248, 0.35);
  }

  /*shooting stars*/
  .shooting-star {
    position: absolute;
    height: 2px;
    width: 130px;
    background: linear-gradient(90deg, #ffffff, rgba(186, 230, 253, 0.4), transparent);
    border-radius: 999px;
    filter: drop-shadow(0 0 6px #bae6fd);
    opacity: 0;
  }

  .shooting-star::before {
    content: "";
    position: absolute;
    left: 0;
    top: -1.5px;
    width: 5px;
    height: 5px;
    border-radius: 50%;
    background: #ffffff;
    box-shadow: 0 0 10px 2px #e0f2fe;
  }

  .s1 { top: 12%; left: 95%; animation: shootDiag 11s linear infinite; animation-delay: 2s; }
  .s2 { top: 42%; left: 102%; width: 160px; animation: shootDiag 16s linear infinite; animation-delay: 8s; }
  .s3 { top: 5%;  left: 65%; width: 100px; animation: shootDiag 21s linear infinite; animation-delay: 14s; }

  @keyframes shootDiag {
    0%   { transform: rotate(-32deg) translateX(0); opacity: 0; }
    2%   { opacity: 1; }
    10%  { transform: rotate(-32deg) translateX(-950px); opacity: 0; }
    100% { transform: rotate(-32deg) translateX(-950px); opacity: 0; }
  }

  /*layers*/
  pluto-notebook {
    position: relative;
    z-index: 10;
    background: transparent !important;
  }
  pluto-cell {
    position: relative;
    z-index: 1;
  }
  pluto-cell:has(.space-fx) {
    z-index: 0 !important;
  }
  pluto-cell .markdown {
    color: #e2e8f0 !important;
  }
  pluto-cell .markdown h1, 
  pluto-cell .markdown h2, 
  pluto-cell .markdown h3, 
  pluto-cell .markdown h4 {
    color: #ffffff !important;
  }
</style>

<div class="space-fx">
  <div class="sun-flare"></div>
  <div class="earth-planet"></div>
  <div class="shooting-star s1"></div>
  <div class="shooting-star s2"></div>
  <div class="shooting-star s3"></div>
</div>
"""

# ╔═╡ c7ba8753-ec1a-4075-be46-e10dd72f0b54
html"""
<div class='cr3-wrap'>
<style>
.cr3-wrap{font-family:-apple-system,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#e6e9ff;background:#060818;border:1px solid rgba(140,160,255,.20);border-radius:14px;padding:10px;box-shadow:0 10px 34px rgba(0,0,0,.5);-webkit-user-select:none;user-select:none;box-sizing:border-box;max-width:980px;margin:6px auto}
.cr3-wrap *{box-sizing:border-box}
.cr3-stage{position:relative;width:100%;aspect-ratio:16/10;border-radius:10px;overflow:hidden;background:#04050f}
.cr3-canvas{position:absolute;left:0;top:0;width:100%;height:100%;display:block;cursor:grab;touch-action:none}
.cr3-canvas:active{cursor:grabbing}
.cr3-row{display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px;margin-top:9px;font-size:13px}
.cr3-row label{display:flex;align-items:center;gap:7px;color:#b9c0ee}
.cr3-wrap button{font:inherit;font-size:12.5px;color:#dfe4ff;background:rgba(120,135,255,.12);border:1px solid rgba(150,165,255,.30);border-radius:999px;padding:5px 12px;cursor:pointer;transition:background .15s,border-color .15s}
.cr3-wrap button:hover{background:rgba(120,135,255,.26)}
.cr3-wrap button.on{background:linear-gradient(135deg,#5b6dff,#9b5bff);border-color:transparent;color:#fff}
.cr3-wrap input[type=range]{accent-color:#8f9bff;width:150px;vertical-align:middle}
.cr3-wrap input[type=checkbox]{accent-color:#ff6fd8}
.cr3-val{display:inline-block;min-width:44px;font-variant-numeric:tabular-nums;color:#fff}
.cr3-sep{width:1px;height:20px;background:rgba(150,165,255,.25)}
.cr3-note{margin-top:9px;font-size:13px;line-height:1.5;color:#c9cffa;min-height:40px}
.cr3-note b{color:#fff}
.cr3-pink{color:#ff7fe0}
.cr3-cyan{color:#6df3ff}
.cr3-foot{margin-top:4px;font-size:11px;color:#7f87b8}
</style>
<div class='cr3-stage'><canvas class='cr3-canvas'></canvas></div>
<div class='cr3-row'>
  <span style='color:#9aa3d8'>Mass ratio</span>
  <button class='cr3-pre' data-mu='0.01215'>Earth–Moon</button>
  <button class='cr3-pre' data-mu='0.1085'>Pluto–Charon</button>
  <button class='cr3-pre' data-mu='0.15'>Exaggerated</button>
  <label>μ <input class='cr3-mu' type='range' min='0.01' max='0.30' step='0.0005' value='0.15'><span class='cr3-val cr3-muval'>0.1500</span></label>
</div>
<div class='cr3-row'>
  <span style='color:#9aa3d8'>Drop the ball</span>
  <button class='cr3-sc' data-sc='L1'>Balanced at L1</button>
  <button class='cr3-sc' data-sc='L4'>On the L4 hilltop</button>
  <button class='cr3-sc' data-sc='MOON'>Orbiting the Moon</button>
  <span class='cr3-sep'></span>
  <label><input class='cr3-twin' type='checkbox' checked> twin ball 0.001 away</label>
  <label>speed <input class='cr3-speed' type='range' min='0.25' max='3' step='0.25' value='1' style='width:90px'></label>
  <button class='cr3-pause'>Pause</button>
  <button class='cr3-spin'>Auto-rotate</button>
</div>
<div class='cr3-note'></div>
<div class='cr3-foot'>Drag to rotate · scroll to zoom · double-click to reset the view. Planets are drawn larger than life, and gravity is softened inside them so nothing blows up.</div>

<script>
(function () {
  'use strict';
  var me = (typeof currentScript !== 'undefined' && currentScript) || document.currentScript;
  var root = me.parentElement;
  function q(s) { return root.querySelector(s); }
  function qa(s) { return root.querySelectorAll(s); }
  var cv = q('.cr3-canvas'), ctx = cv.getContext('2d'), stage = q('.cr3-stage');
  var sc = document.createElement('canvas'), sctx = sc.getContext('2d');
  var lay = document.createElement('canvas'), lctx = lay.getContext('2d');
  var bg = document.createElement('canvas'), bctx = bg.getContext('2d', { willReadFrequently: true });
  var W = 800, H = 500, DPR = 1, bgd = null;

  /* ---------------- tunable look & feel ---------------- */
  var X0 = -1.55, X1 = 1.75, Y0 = -1.3, Y1 = 1.3;   // region drawn (rotating-frame units)
  var NX = 140, NY = 106;                           // mesh resolution
  var KZ = 0.44, S0 = 0.10, HM = 3.0, STOP = 6.0;  // height squash: h = ln(1 + (Omega-Omega_L4)/S0), z = -KZ*h/sqrt(1+(h/HM)^2)
  var TIME_RATE = 1.6;                             // simulated time units per real second
  var TWIN_DY = 0.001;                             // how far the twin ball starts from the first
  var MAXT = 700;                                  // trail length (points)

  /* ---------------- physics (softened CR3BP, rotating frame) ---------------- */
  var P = { mu: 0.15 }, OREF = 0, LP = {}, AX = 0, AY = 0, OMW = 0;
  function setMu(mu) {
    P.mu = mu;
    P.RE = 0.085 * Math.cbrt(1 - mu);
    P.RM = Math.max(0.026, 0.085 * Math.cbrt(mu));
    P.e1 = 1.25 * P.RE; P.e2 = 1.25 * P.RM;
    P.e1s = P.e1 * P.e1; P.e2s = P.e2 * P.e2;
    findPoints();
    buildMesh();
  }
  function omega(x, y) {
    var a = x + P.mu, b = x - 1 + P.mu, y2 = y * y;
    return 0.5 * (x * x + y2) + (1 - P.mu) / Math.sqrt(a * a + y2 + P.e1s) + P.mu / Math.sqrt(b * b + y2 + P.e2s);
  }
  function acc(x, y, vx, vy) {
    var a = x + P.mu, b = x - 1 + P.mu, y2 = y * y;
    var d1 = a * a + y2 + P.e1s, d2 = b * b + y2 + P.e2s;
    var i1 = (1 - P.mu) / (d1 * Math.sqrt(d1)), i2 = P.mu / (d2 * Math.sqrt(d2));
    AX = 2 * vy + x - i1 * a - i2 * b;
    AY = -2 * vx + y - i1 * y - i2 * y;
  }
  function rk4(u, h) {
    var x = u[0], y = u[1], vx = u[2], vy = u[3], hh = 0.5 * h;
    acc(x, y, vx, vy);
    var a1x = vx, a1y = vy, a1u = AX, a1v = AY;
    acc(x + hh * a1x, y + hh * a1y, vx + hh * a1u, vy + hh * a1v);
    var a2x = vx + hh * a1u, a2y = vy + hh * a1v, a2u = AX, a2v = AY;
    acc(x + hh * a2x, y + hh * a2y, vx + hh * a2u, vy + hh * a2v);
    var a3x = vx + hh * a2u, a3y = vy + hh * a2v, a3u = AX, a3v = AY;
    acc(x + h * a3x, y + h * a3y, vx + h * a3u, vy + h * a3v);
    var a4x = vx + h * a3u, a4y = vy + h * a3v, a4u = AX, a4v = AY;
    u[0] = x + h / 6 * (a1x + 2 * a2x + 2 * a3x + a4x);
    u[1] = y + h / 6 * (a1y + 2 * a2y + 2 * a3y + a4y);
    u[2] = vx + h / 6 * (a1u + 2 * a2u + 2 * a3u + a4u);
    u[3] = vy + h / 6 * (a1v + 2 * a2v + 2 * a3v + a4v);
  }
  function f1d(x) {
    var a = x + P.mu, b = x - 1 + P.mu;
    return x - (1 - P.mu) * a / Math.pow(a * a + P.e1s, 1.5) - P.mu * b / Math.pow(b * b + P.e2s, 1.5);
  }
  function scanRoot(lo, hi) {
    var n = 600, xp = lo, fp = f1d(lo);
    for (var i = 1; i <= n; i++) {
      var xx = lo + (hi - lo) * i / n, ff = f1d(xx);
      if (fp * ff < 0) {
        var a = xp, b = xx;
        for (var k = 0; k < 50; k++) { var m = 0.5 * (a + b); if (f1d(a) * f1d(m) <= 0) b = m; else a = m; }
        return 0.5 * (a + b);
      }
      xp = xx; fp = ff;
    }
    return null;
  }
  function equil(sgn) {
    var x = 0.5 - P.mu, y = sgn * Math.sqrt(3) / 2, h = 1e-5;
    for (var k = 0; k < 30; k++) {
      acc(x, y, 0, 0); var fx = AX, fy = AY;
      acc(x + h, y, 0, 0); var fxx = (AX - fx) / h, fyx = (AY - fy) / h;
      acc(x, y + h, 0, 0); var fxy = (AX - fx) / h, fyy = (AY - fy) / h;
      var det = fxx * fyy - fxy * fyx;
      var dx = (fx * fyy - fy * fxy) / det, dy = (fy * fxx - fx * fyx) / det;
      x -= dx; y -= dy;
      if (Math.abs(dx) + Math.abs(dy) < 1e-12) break;
    }
    return { x: x, y: y };
  }
  function findPoints() {
    LP.L1 = { x: scanRoot(-P.mu + 2.5 * P.e1, 1 - P.mu - 2.5 * P.e2), y: 0 };
    LP.L2 = { x: scanRoot(1 - P.mu + 2.5 * P.e2, 2.4), y: 0 };
    LP.L3 = { x: scanRoot(-2.4, -P.mu - 2.5 * P.e1), y: 0 };
    LP.L4 = equil(1); LP.L5 = equil(-1);
    OREF = omega(LP.L4.x, LP.L4.y);
    OMW = omega(-P.mu, 0);
  }
  function hgt(om) { var s = om - OREF; if (s < 0) s = 0; var h = Math.log(1 + s / S0); return -KZ * h / Math.sqrt(1 + (h / HM) * (h / HM)); }
  function zsurf(x, y) { return hgt(omega(x, y)); }

  /* ---------------- mesh ---------------- */
  var VZ, VO, VX, VY, CR, CG, CB, FR, FG, FB, QO, QM, QFD;
  function cmap(t) {  // 0 = hilltop (bright) ... 1 = deepest well (dark)
    var stops = [[0.00, 255, 238, 170], [0.14, 255, 176, 70], [0.32, 232, 70, 120], [0.55, 120, 44, 150], [0.80, 38, 30, 105], [1.00, 7, 10, 32]];
    for (var i = 1; i < stops.length; i++) {
      if (t <= stops[i][0]) {
        var a = stops[i - 1], b = stops[i], f = (t - a[0]) / (b[0] - a[0]);
        return [a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f];
      }
    }
    return [7, 10, 32];
  }
  function buildMesh() {
    var nv = (NX + 1) * (NY + 1);
    VZ = new Float32Array(nv); VO = new Float32Array(nv); VX = new Float32Array(NX + 1); VY = new Float32Array(NY + 1);
    var i, j;
    for (i = 0; i <= NX; i++) VX[i] = X0 + (X1 - X0) * i / NX;
    for (j = 0; j <= NY; j++) VY[j] = Y0 + (Y1 - Y0) * j / NY;
    for (j = 0; j <= NY; j++) for (i = 0; i <= NX; i++) {
      var om = omega(VX[i], VY[j]); VO[j * (NX + 1) + i] = om; VZ[j * (NX + 1) + i] = hgt(om);
    }
    var nq = NX * NY;
    CR = new Uint8Array(nq); CG = new Uint8Array(nq); CB = new Uint8Array(nq);
    FR = new Uint8Array(nq); FG = new Uint8Array(nq); FB = new Uint8Array(nq);
    QO = new Float32Array(nq); QM = new Uint8Array(nq); QFD = new Float32Array(nq);
    var dx = (X1 - X0) / NX, dy = (Y1 - Y0) / NY, topv = Math.log(1 + STOP / S0);
    var Lx = 0.50, Ly = 0.35, Lz = 0.80, ln = Math.sqrt(Lx * Lx + Ly * Ly + Lz * Lz); Lx /= ln; Ly /= ln; Lz /= ln;
    for (j = 0; j < NY; j++) for (i = 0; i < NX; i++) {
      var v00 = j * (NX + 1) + i, v10 = v00 + 1, v01 = v00 + NX + 1, v11 = v01 + 1;
      var om = 0.25 * (VO[v00] + VO[v10] + VO[v01] + VO[v11]);
      var dzx = ((VZ[v10] + VZ[v11]) - (VZ[v00] + VZ[v01])) / (2 * dx);
      var dzy = ((VZ[v01] + VZ[v11]) - (VZ[v00] + VZ[v10])) / (2 * dy);
      var nl = Math.sqrt(dzx * dzx + dzy * dzy + 1);
      var lam = Math.max(0, (-dzx * Lx - dzy * Ly + Lz) / nl);
      var t = Math.min(1, Math.log(1 + Math.max(0, om - OREF) / S0) / topv);
      var c = cmap(t), sh = 0.55 + 0.62 * lam;
      var r = Math.min(255, c[0] * sh), g = Math.min(255, c[1] * sh), b = Math.min(255, c[2] * sh);
      var id = j * NX + i;
      var mxq = (VX[i] + 0.5 * dx - 0.10) / 1.67, myq = (VY[j] + 0.5 * dy) / 1.29;
      var rr2 = mxq * mxq + myq * myq; QM[id] = (rr2 <= 1) ? 1 : 0;
      var fade = Math.min(1, Math.max(0, (rr2 - 0.80) / 0.20)); QFD[id] = fade * fade * (3 - 2 * fade);
      QO[id] = om;
      CR[id] = r; CG[id] = g; CB[id] = b;
      var fl = 0.55 + 0.45 * lam;                          // forbidden region: deep navy 'shadow' that keeps a hint of the colours
      FR[id] = 0.26 * r + 0.60 * 20 * fl + 4; FG[id] = 0.26 * g + 0.60 * 28 * fl + 6; FB[id] = 0.28 * b + 0.70 * 84 * fl + 14;
    }
  }

  /* ---------------- procedural planets ---------------- */
  function hash3(ix, iy, iz) {
    var h = Math.imul(ix, 374761393) ^ Math.imul(iy, 668265263) ^ Math.imul(iz, 1274126177);
    h = Math.imul(h ^ (h >>> 13), 1274126177); h ^= h >>> 16;
    return (h >>> 0) / 4294967296;
  }
  function vnoise(x, y, z) {
    var ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z);
    var fx = x - ix, fy = y - iy, fz = z - iz;
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz);
    function L(a, b, t) { return a + (b - a) * t; }
    return L(L(L(hash3(ix, iy, iz), hash3(ix + 1, iy, iz), fx), L(hash3(ix, iy + 1, iz), hash3(ix + 1, iy + 1, iz), fx), fy),
             L(L(hash3(ix, iy, iz + 1), hash3(ix + 1, iy, iz + 1), fx), L(hash3(ix, iy + 1, iz + 1), hash3(ix + 1, iy + 1, iz + 1), fx), fy), fz);
  }
  function fbm(x, y, z, oct) {
    var a = 0.5, s = 0, f = 1, n = 0;
    for (var k = 0; k < oct; k++) { s += a * vnoise(x * f, y * f, z * f); n += a; f *= 2.03; a *= 0.5; }
    return s / n;
  }
  function sstep(a, b, x) { var t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); }
  function mix(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; }
  function makeSprite(kind) {
    var S = 168, c = document.createElement('canvas'); c.width = c.height = S;
    var g = c.getContext('2d'), img = g.createImageData(S, S), d = img.data, R = S / 2;
    var lx = 0.62, ly = -0.50, lz = 0.60, ll = Math.sqrt(lx * lx + ly * ly + lz * lz); lx /= ll; ly /= ll; lz /= ll;
    var hx = lx, hy = ly, hz = lz + 1, hl = Math.sqrt(hx * hx + hy * hy + hz * hz); hx /= hl; hy /= hl; hz /= hl;
    for (var py = 0; py < S; py++) for (var px = 0; px < S; px++) {
      var nx = (px + 0.5 - R) / R, ny = (py + 0.5 - R) / R, rr = nx * nx + ny * ny;
      if (rr >= 1) continue;
      var nz = Math.sqrt(1 - rr), col, water = false, ca = 0;
      if (kind === 'earth') {
        var h = fbm(nx * 1.9 + 3.1, ny * 1.9 + 1.7, nz * 1.9 + 5.3, 5);
        if (Math.abs(ny) > 0.88 + 0.06 * (h - 0.5)) col = [238, 246, 255];
        else if (h > 0.52) {
          var e = Math.min(1, (h - 0.52) / 0.16);
          col = mix([44, 124, 62], [150, 130, 82], e);
          if (e > 0.9) col = mix(col, [215, 215, 210], (e - 0.9) * 10);
        } else {
          col = mix([42, 112, 190], [8, 32, 104], Math.min(1, (0.52 - h) / 0.17)); water = true;
        }
        var cl = fbm(nx * 3.3 + 9.0, ny * 3.6 + 2.0, nz * 3.3 + 4.0, 5);
        ca = sstep(0.52, 0.70, cl) * 0.85; col = mix(col, [255, 255, 255], ca);
      } else if (kind === 'pluto') {
        var h2 = fbm(nx * 2.2 + 1.3, ny * 2.2 + 8.1, nz * 2.2 + 2.7, 5);
        col = mix([196, 150, 118], [112, 78, 66], sstep(0.40, 0.62, h2));
        var hv = fbm(nx * 1.1 + 5.0 + 0.5, ny * 1.1 + 0.4, nz * 1.1 + 3.3, 4);
        col = mix(col, [244, 226, 212], sstep(0.50, 0.62, hv) * 0.9);
      } else {
        var m = fbm(nx * 2.0 + 4.0, ny * 2.0 + 1.0, nz * 2.0 + 7.0, 5);
        var gray = 128 + 78 * (m - 0.5) * 2.2;
        var mare = sstep(0.50, 0.60, fbm(nx * 1.2 + 2.2, ny * 1.2 + 6.1, nz * 1.2 + 0.3, 3));
        gray *= 1 - 0.28 * mare;
        var cr = vnoise(nx * 13 + 3, ny * 13 + 5, nz * 13 + 1);
        if (cr < 0.17) gray *= 0.62; else if (cr > 0.86) gray *= 1.18;
        col = [gray, gray * 0.985, gray * 0.95];
      }
      var lam = Math.max(0, nx * lx + ny * ly + nz * lz), sh = 0.10 + 0.95 * lam;
      var r = col[0] * sh, gg = col[1] * sh, b = col[2] * sh;
      if (water) { var sp = Math.pow(Math.max(0, nx * hx + ny * hy + nz * hz), 60) * 0.7 * (1 - ca); r += 255 * sp; gg += 255 * sp; b += 255 * sp; }
      if (kind === 'earth') { var rim = Math.pow(1 - nz, 3) * (0.3 + 0.9 * lam); r += 70 * rim; gg += 130 * rim; b += 255 * rim; }
      var al = Math.min(1, (1 - Math.sqrt(rr)) * R / 1.6), o = (py * S + px) * 4;
      d[o] = Math.min(255, r); d[o + 1] = Math.min(255, gg); d[o + 2] = Math.min(255, b); d[o + 3] = 255 * al;
    }
    g.putImageData(img, 0, 0);
    return c;
  }
  var SPR = { earth: makeSprite('earth'), pluto: makeSprite('pluto'), moon: makeSprite('moon') };
  var NAMES = { primary: 'Earth', secondary: 'Moon', pk: 'earth' };

  /* ---------------- camera ---------------- */
  var CAM0 = { yaw: -0.30, pitch: 0.95, dist: 6.0, tx: 0.1, ty: 0.0, tz: -0.45 };
  var cam = { yaw: CAM0.yaw, pitch: CAM0.pitch, dist: CAM0.dist, tx: CAM0.tx, ty: CAM0.ty, tz: CAM0.tz };
  var cs = {}, cpos = [0, 0, 0], pj = [0, 0, 0, 0];
  function updCam() {
    cs.cy = Math.cos(cam.yaw); cs.sy = Math.sin(cam.yaw); cs.cp = Math.cos(cam.pitch); cs.sp = Math.sin(cam.pitch);
    cs.F = 1.39 * W;
    cpos[0] = cam.tx - cam.dist * cs.cp * cs.sy; cpos[1] = cam.ty - cam.dist * cs.cp * cs.cy; cpos[2] = cam.tz + cam.dist * cs.sp;
  }
  function proj(x, y, z, o) {
    var X = x - cam.tx, Y = y - cam.ty, Z = z - cam.tz;
    var x1 = X * cs.cy - Y * cs.sy, y1 = X * cs.sy + Y * cs.cy;
    var depth = cam.dist + y1 * cs.cp - Z * cs.sp, up = y1 * cs.sp + Z * cs.cp, f = cs.F / depth;
    o[0] = W * 0.5 + x1 * f; o[1] = H * 0.52 - up * f; o[2] = depth; o[3] = f;
  }
  function hidden(x, y, z) {            // is the point behind the terrain, as seen from the camera?
    var N = 26;
    for (var k = 1; k < N; k++) {
      var t = k / N, px = cpos[0] + (x - cpos[0]) * t, py = cpos[1] + (y - cpos[1]) * t, pz = cpos[2] + (z - cpos[2]) * t;
      if (px < X0 || px > X1 || py < Y0 || py > Y1) continue;
      if (zsurf(px, py) > pz + 0.012 * (1 - t) + 0.004) return true;
    }
    return false;
  }

  /* ---------------- landscape layer (cached; redrawn only when the view or the energy changes) ---------------- */
  var SXa, SYa, SDa, dirty = true, coarse = false, thrOm = -1e9;
  function drawBg() {
    bg.width = W; bg.height = H;
    var g = bctx.createRadialGradient(W * 0.5, H * 0.42, H * 0.04, W * 0.5, H * 0.5, H * 1.0);
    g.addColorStop(0, '#171d52'); g.addColorStop(0.5, '#0a0e2c'); g.addColorStop(1, '#03040d');
    bctx.fillStyle = g; bctx.fillRect(0, 0, W, H);
    bgd = bctx.getImageData(0, 0, W, H).data;                // star-free copy, used to fade the sheet edge
    var s = 20260512; function rnd() { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 4294967296; }
    for (var i = 0; i < 260; i++) {
      var x = rnd() * W, y = rnd() * H, r = (0.35 + Math.pow(rnd(), 3) * 1.5) * DPR, a = 0.25 + 0.75 * rnd();
      bctx.fillStyle = rnd() < 0.3 ? 'rgba(255,225,190,' + a + ')' : 'rgba(205,220,255,' + a + ')';
      bctx.beginPath(); bctx.arc(x, y, r, 0, 6.2832); bctx.fill();
    }
  }
  var segs = [];
  function collect(a, b, c, d, oa, ob, oc, od, ci, cj, st) {   // marching squares on one quad -> screen segment + world point for the depth test
    var pts = [];
    function edge(p, q2, op, oq) {
      if ((op < thrOm) !== (oq < thrOm)) { var t = (thrOm - op) / (oq - op); pts.push(SXa[p] + (SXa[q2] - SXa[p]) * t, SYa[p] + (SYa[q2] - SYa[p]) * t); }
    }
    edge(a, b, oa, ob); edge(b, d, ob, od); edge(c, d, oc, od); edge(a, c, oa, oc);
    if (pts.length < 4) return;
    var wx = VX[ci] + 0.5 * st * (X1 - X0) / NX, wy = VY[cj] + 0.5 * st * (Y1 - Y0) / NY, wz = zsurf(wx, wy);
    segs.push(pts[0], pts[1], pts[2], pts[3], wx, wy, wz);
    if (pts.length >= 8) segs.push(pts[4], pts[5], pts[6], pts[7], wx, wy, wz);
  }
  function renderScene() {
    var stride = coarse ? 3 : 1, i, j, k;
    updCam();
    lctx.clearRect(0, 0, W, H);
    var nvx = NX + 1;
    if (!SXa) { SXa = new Float32Array(nvx * (NY + 1)); SYa = new Float32Array(nvx * (NY + 1)); SDa = new Float32Array(nvx * (NY + 1)); }
    for (j = 0; j <= NY; j += stride) for (i = 0; i <= NX; i += stride) {
      var v = j * nvx + i; proj(VX[i], VY[j], VZ[v], pj); SXa[v] = pj[0]; SYa[v] = pj[1]; SDa[v] = pj[2];
    }
    var ids = [], keys = [];
    for (j = 0; j + stride <= NY; j += stride) for (i = 0; i + stride <= NX; i += stride) {
      var a = j * nvx + i, b = a + stride, c = a + stride * nvx, d = c + stride;
      if (!QM[j * NX + i]) continue;
      ids.push(j * NX + i); keys.push(0.25 * (SDa[a] + SDa[b] + SDa[c] + SDa[d]));
    }
    var order = new Array(ids.length); for (k = 0; k < order.length; k++) order[k] = k;
    order.sort(function (p, q2) { return keys[q2] - keys[p]; });

    // planets: depth + screen radius
    var pl = [];
    function addPlanet(x, Rv, spr, name) {                  // Rv = drawn radius (larger than life)
      var zb = zsurf(x, 0); proj(x, 0, zb + 1.1 * Rv, pj);
      pl.push({ sx: pj[0], sy: pj[1], dep: pj[2], r: Rv * pj[3], spr: spr, name: name, big: spr === 'earth' || spr === 'pluto', hid: hidden(x, 0, zb + 1.1 * Rv + Rv) });
    }
    addPlanet(-P.mu, 1.3 * P.RE, NAMES.pk, NAMES.primary); addPlanet(1 - P.mu, Math.max(1.3 * P.RM, 0.065), 'moon', NAMES.secondary);
    pl.sort(function (p, q2) { return q2.dep - p.dep; });
    var pi = 0, hasThr = thrOm > -1e8; segs.length = 0;
    function tint(R, G, B, fd, bi) {                        // quad colour, faded toward the (star-free) background near the sheet edge
      if (fd > 0) { R += (bgd[bi] - R) * fd; G += (bgd[bi + 1] - G) * fd; B += (bgd[bi + 2] - B) * fd; }
      return 'rgb(' + (R | 0) + ',' + (G | 0) + ',' + (B | 0) + ')';
    }
    function drawPlanet(p) {
      if (p.big && p.spr === 'earth') {
        var gl = lctx.createRadialGradient(p.sx, p.sy, p.r * 0.9, p.sx, p.sy, p.r * 1.45);
        gl.addColorStop(0, 'rgba(110,170,255,0.38)'); gl.addColorStop(1, 'rgba(110,170,255,0)');
        lctx.fillStyle = gl; lctx.beginPath(); lctx.arc(p.sx, p.sy, p.r * 1.45, 0, 6.2832); lctx.fill();
      }
      lctx.drawImage(SPR[p.spr], p.sx - p.r, p.sy - p.r, 2 * p.r, 2 * p.r);
    }

    lctx.lineJoin = 'round'; lctx.lineWidth = Math.max(0.6, 0.7 * DPR);
    for (k = 0; k < order.length; k++) {
      var o = order[k], id = ids[o], ci = id % NX, cj = (id / NX) | 0;
      while (pi < pl.length && keys[o] < pl[pi].dep) { drawPlanet(pl[pi]); pi++; }
      var a2 = cj * nvx + ci, b2 = a2 + stride, c2 = a2 + stride * nvx, d2 = c2 + stride;
      var o1 = VO[a2], o2 = VO[b2], o3 = VO[c2], o4 = VO[d2];
      var nb = hasThr ? ((o1 < thrOm ? 1 : 0) + (o2 < thrOm ? 1 : 0) + (o3 < thrOm ? 1 : 0) + (o4 < thrOm ? 1 : 0)) : 0;
      var fd = QFD[id], bi = 0;
      if (fd > 0) {
        var qx = Math.min(W - 1, Math.max(0, ((SXa[a2] + SXa[d2]) * 0.5) | 0)), qy = Math.min(H - 1, Math.max(0, ((SYa[a2] + SYa[d2]) * 0.5) | 0));
        bi = (qy * W + qx) * 4;
      }
      var col = nb === 4 ? tint(FR[id], FG[id], FB[id], fd, bi) : tint(CR[id], CG[id], CB[id], fd, bi);
      lctx.beginPath();
      lctx.moveTo(SXa[a2], SYa[a2]); lctx.lineTo(SXa[b2], SYa[b2]); lctx.lineTo(SXa[d2], SYa[d2]); lctx.lineTo(SXa[c2], SYa[c2]); lctx.closePath();
      lctx.fillStyle = col; lctx.strokeStyle = col; lctx.fill(); lctx.stroke();
      if (nb > 0 && nb < 4) {                                  // quad crossed by the zero-velocity curve: paint the forbidden part exactly
        var px = [SXa[a2], SXa[b2], SXa[d2], SXa[c2]], py = [SYa[a2], SYa[b2], SYa[d2], SYa[c2]], po = [o1, o2, o4, o3], m, nn, t2, qxs = [], qys = [];
        for (m = 0; m < 4; m++) {
          nn = (m + 1) & 3;
          var in1 = po[m] < thrOm, in2 = po[nn] < thrOm;
          if (in1) { qxs.push(px[m]); qys.push(py[m]); }
          if (in1 !== in2) { t2 = (thrOm - po[m]) / (po[nn] - po[m]); qxs.push(px[m] + (px[nn] - px[m]) * t2); qys.push(py[m] + (py[nn] - py[m]) * t2); }
        }
        lctx.beginPath(); lctx.moveTo(qxs[0], qys[0]);
        for (m = 1; m < qxs.length; m++) lctx.lineTo(qxs[m], qys[m]);
        lctx.closePath(); lctx.fillStyle = tint(FR[id], FG[id], FB[id], fd, bi); lctx.fill();
        collect(a2, b2, c2, d2, o1, o2, o3, o4, ci, cj, stride);
      }
    }
    while (pi < pl.length) { drawPlanet(pl[pi]); pi++; }
    if (segs.length) {                                       // zero-velocity curve, drawn last but hidden where terrain blocks it
      lctx.save(); lctx.strokeStyle = 'rgba(150,246,255,0.97)'; lctx.lineWidth = 1.9 * DPR; lctx.lineCap = 'round';
      lctx.shadowColor = 'rgba(70,215,255,0.95)'; lctx.shadowBlur = 5 * DPR; lctx.beginPath();
      for (k = 0; k < segs.length; k += 7) {
        if (hidden(segs[k + 4], segs[k + 5], segs[k + 6] + 0.01)) continue;
        lctx.moveTo(segs[k], segs[k + 1]); lctx.lineTo(segs[k + 2], segs[k + 3]);
      }
      lctx.stroke(); lctx.restore();
    }
    sctx.drawImage(bg, 0, 0); sctx.drawImage(lay, 0, 0);
    for (k = 0; k < pl.length; k++) if (pl[k].hid) {         // planet hidden behind terrain: show a ghost so it can always be found
      sctx.globalAlpha = 0.5; sctx.drawImage(SPR[pl[k].spr], pl[k].sx - pl[k].r, pl[k].sy - pl[k].r, 2 * pl[k].r, 2 * pl[k].r); sctx.globalAlpha = 1;
      sctx.strokeStyle = 'rgba(255,255,255,0.55)'; sctx.lineWidth = 1.1 * DPR; sctx.setLineDash([3 * DPR, 3 * DPR]);
      sctx.beginPath(); sctx.arc(pl[k].sx, pl[k].sy, pl[k].r + 2 * DPR, 0, 6.2832); sctx.stroke(); sctx.setLineDash([]);
    }

    // Lagrange labels
    var labs = [['L1', LP.L1, 'pass'], ['L2', LP.L2, 'pass'], ['L3', LP.L3, 'pass'], ['L4', LP.L4, 'hilltop'], ['L5', LP.L5, 'hilltop']];
    var fs = Math.max(11, Math.round(W / 66));
    sctx.font = '600 ' + fs + 'px -apple-system,Segoe UI,Roboto,sans-serif'; sctx.textAlign = 'center'; sctx.textBaseline = 'middle';
    for (k = 0; k < labs.length; k++) {
      var Lp = labs[k][1]; proj(Lp.x, Lp.y, zsurf(Lp.x, Lp.y) + 0.02, pj);
      var hill = labs[k][2] === 'hilltop';
      sctx.beginPath(); sctx.arc(pj[0], pj[1], 3.2 * DPR, 0, 6.2832);
      sctx.fillStyle = hill ? '#ffe9a8' : '#9ff1ff'; sctx.shadowColor = hill ? '#ffd36e' : '#5ee7ff'; sctx.shadowBlur = 8 * DPR; sctx.fill(); sctx.shadowBlur = 0;
      sctx.fillStyle = 'rgba(8,10,30,0.7)'; var tw = sctx.measureText(labs[k][0]).width + 10 * DPR;
      sctx.fillRect(pj[0] - tw / 2, pj[1] - fs * 1.9, tw, fs * 1.25);
      sctx.fillStyle = '#fff'; sctx.fillText(labs[k][0], pj[0], pj[1] - fs * 1.28);
    }
    for (k = 0; k < pl.length; k++) {
      sctx.fillStyle = pl[k].hid ? 'rgba(255,255,255,0.7)' : 'rgba(255,255,255,0.92)'; sctx.font = '600 ' + fs + 'px -apple-system,Segoe UI,Roboto,sans-serif';
      sctx.shadowColor = 'rgba(0,0,0,0.9)'; sctx.shadowBlur = 4 * DPR;
      sctx.fillText(pl[k].name, pl[k].sx, pl[k].sy + pl[k].r + fs * 1.1); sctx.shadowBlur = 0;
    }
    dirty = false;
  }

  /* ---------------- simulation ---------------- */
  var sim = null, scenario = 'L1', paused = false, wantTwin = true, speed = 1, spin = false;
  function mkState(kind) {
    var mu = P.mu, u;
    if (kind === 'L1') u = [LP.L1.x, 0, -0.04, 0.012];
    else if (kind === 'L4') u = [LP.L4.x + 0.005, LP.L4.y, 0, 0];
    else { var rH = Math.cbrt(mu / 3), r0 = 0.4 * rH; u = [1 - mu - r0, 0, 0, -0.75 * Math.sqrt(mu / r0)]; }
    return u;
  }
  function launch(kind) {
    scenario = kind;
    var u = mkState(kind), tw = u.slice(); tw[1] += TWIN_DY;
    sim = { t: 0, u: new Float64Array(u), w: new Float64Array(tw), tr: { xs: [], ys: [] }, tw: { xs: [], ys: [] }, sep: [], lastT: -1, endAt: 0 };
    var v2 = u[2] * u[2] + u[3] * u[3];
    sim.C = 2 * omega(u[0], u[1]) - v2;
    thrOm = 0.5 * sim.C; dirty = true;
    pushTrails();
    setNote();
    for (var b = qa('.cr3-sc'), i = 0; i < b.length; i++) b[i].className = 'cr3-sc' + (b[i].getAttribute('data-sc') === kind ? ' on' : '');
  }
  function pushTrails() {
    sim.tr.xs.push(sim.u[0]); sim.tr.ys.push(sim.u[1]);
    if (wantTwin) { sim.tw.xs.push(sim.w[0]); sim.tw.ys.push(sim.w[1]); if (sim.tw.xs.length > MAXT) { sim.tw.xs.shift(); sim.tw.ys.shift(); } }
    if (sim.tr.xs.length > MAXT) { sim.tr.xs.shift(); sim.tr.ys.shift(); }
    if (wantTwin) { sim.sep.push(Math.hypot(sim.u[0] - sim.w[0], sim.u[1] - sim.w[1])); if (sim.sep.length > 400) sim.sep.shift(); }
  }
  function hLoc(u) {                       // smaller steps near the planets so the Jacobi constant stays constant
    var dE = Math.sqrt(Math.pow(u[0] + P.mu, 2) + u[1] * u[1] + P.e1s), dM = Math.sqrt(Math.pow(u[0] - 1 + P.mu, 2) + u[1] * u[1] + P.e2s);
    return Math.max(2e-4, 0.02 * Math.min(dE, dM) / (Math.sqrt(u[2] * u[2] + u[3] * u[3]) + 0.25));
  }
  function stepSim(dt) {
    if (!sim) return;
    if (sim.endAt) { if (performance.now() > sim.endAt) launch(scenario); return; }
    var left = dt * TIME_RATE * speed, guard = 0;
    while (left > 1e-9 && guard++ < 6000) {
      var h = Math.min(left, 0.004, hLoc(sim.u));
      if (wantTwin) h = Math.min(h, hLoc(sim.w));
      rk4(sim.u, h); if (wantTwin) rk4(sim.w, h);
      sim.t += h; left -= h;
      if (sim.t - sim.lastT >= 0.03) { sim.lastT = sim.t; pushTrails(); }
    }
    var x = sim.u[0], y = sim.u[1];
    if (Math.abs(x) > 2.3 || Math.abs(y) > 1.9 || sim.t > (scenario === 'L1' ? 70 : 140)) sim.endAt = performance.now() + 1500;
  }
  function resetTwin() {
    if (!sim) return;
    sim.w = new Float64Array(sim.u); sim.w[1] += TWIN_DY;
    sim.tw = { xs: [], ys: [] }; sim.sep = [];
  }
  function setNote() {
    var n = q('.cr3-note'), mu = P.mu, h;
    var twin = q('.cr3-twin').checked ? ' The <span class=cr3-pink>pink twin</span> starts only 0.001 away from the <span class=cr3-cyan>cyan ball</span>: watch the gap panel. If the gap grows rapidly the motion is chaotic, and if it stays small the orbit is orderly.' : '';
    if (scenario === 'L1') {
      h = '<b>Balanced on the L1 pass.</b> L1 is the lowest gap between the two valleys, and the ball starts there with a tiny push toward ' + NAMES.primary + '. ' +
          'The glowing line is its <b>zero-velocity curve</b>: the dimmed region is higher than the ball’s energy, so it can never go there. ' +
          'The Jacobi constant C never changes, because the Coriolis force turns the ball but does no work.' + twin;
    } else if (scenario === 'L4') {
      h = '<b>L4 is the top of a hill</b>, so a ball placed there should roll off. ' +
          (mu < 0.0385 ? 'Here μ = ' + mu.toFixed(4) + ' is below <b>0.0385</b>, so the Coriolis force keeps bending its path and it circles the hilltop instead of falling (a “tadpole” orbit). This is why asteroids really do sit at Jupiter’s L4 and L5.'
                       : 'Here μ = ' + mu.toFixed(4) + ' is above <b>0.0385</b>, so Coriolis can no longer hold it: it rolls off the hill and wanders away. Slide μ below 0.0385 and try again.') + twin;
    } else {
      h = '<b>Orbiting inside the ' + NAMES.secondary + '’s valley.</b> The ball’s energy is lower than the L1 pass, so the dimmed region walls it in and it stays trapped.' + twin;
    }
    n.innerHTML = h;
  }

  /* ---------------- drawing the moving parts + HUD ---------------- */
  function drawTrail(tr, rgb, wid) {
    var n = tr.xs.length, prev = null, i;
    ctx.lineCap = 'round';
    for (i = 0; i < n; i++) {
      var z = zsurf(tr.xs[i], tr.ys[i]) + 0.012, hid = hidden(tr.xs[i], tr.ys[i], z);
      proj(tr.xs[i], tr.ys[i], z, pj);
      if (prev) {
        var al = Math.pow(i / n, 1.4) * ((hid || prev[2]) ? 0.4 : 1);
        ctx.strokeStyle = 'rgba(' + rgb + ',' + (0.07 + 0.93 * al).toFixed(3) + ')'; ctx.lineWidth = wid * (0.45 + 0.8 * Math.pow(i / n, 1.4)) * DPR;
        ctx.beginPath(); ctx.moveTo(prev[0], prev[1]); ctx.lineTo(pj[0], pj[1]); ctx.stroke();
      }
      prev = [pj[0], pj[1], hid];
    }
  }
  function drawBall(u, rgb) {
    var z = zsurf(u[0], u[1]) + 0.014, hid = hidden(u[0], u[1], z);
    proj(u[0], u[1], z, pj);
    var r = 0.020 * pj[3], gr = hid ? 2.2 : 4.2, ga = hid ? 0.35 : 1;
    var gl = ctx.createRadialGradient(pj[0], pj[1], 0, pj[0], pj[1], r * gr);
    gl.addColorStop(0, 'rgba(' + rgb + ',' + (0.85 * ga) + ')'); gl.addColorStop(0.35, 'rgba(' + rgb + ',' + (0.25 * ga) + ')'); gl.addColorStop(1, 'rgba(' + rgb + ',0)');
    ctx.fillStyle = gl; ctx.beginPath(); ctx.arc(pj[0], pj[1], r * gr, 0, 6.2832); ctx.fill();
    ctx.globalAlpha = hid ? 0.5 : 1; ctx.fillStyle = '#ffffff'; ctx.beginPath(); ctx.arc(pj[0], pj[1], Math.max(2.2 * DPR, r), 0, 6.2832); ctx.fill(); ctx.globalAlpha = 1;
    if (hid) { ctx.strokeStyle = 'rgba(' + rgb + ',0.9)'; ctx.lineWidth = 1.2 * DPR; ctx.beginPath(); ctx.arc(pj[0], pj[1], Math.max(4 * DPR, r * 1.9), 0, 6.2832); ctx.stroke(); }
  }
  function panel(x, y, w, h) {
    ctx.fillStyle = 'rgba(6,8,26,0.72)'; ctx.strokeStyle = 'rgba(150,165,255,0.25)'; ctx.lineWidth = 1 * DPR;
    ctx.beginPath(); ctx.rect(x, y, w, h); ctx.fill(); ctx.stroke();
  }
  function drawHud() {
    var fs = Math.max(10.5, W / 72), pad = 10 * DPR, k = DPR;
    ctx.textBaseline = 'alphabetic'; ctx.textAlign = 'left';
    ctx.font = '600 ' + fs + 'px -apple-system,Segoe UI,Roboto,sans-serif';
    ctx.fillStyle = 'rgba(235,240,255,0.95)'; ctx.fillText('Effective potential  U = −Ω  (rotating frame)', pad, pad + fs);
    ctx.font = fs + 'px -apple-system,Segoe UI,Roboto,sans-serif'; ctx.fillStyle = 'rgba(190,198,240,0.9)';
    ctx.fillText('μ = ' + P.mu.toFixed(4) + '    time = ' + (sim ? sim.t.toFixed(1) : '0.0'), pad, pad + fs * 2.3);
    if (!sim) return;
    if (sim.endAt) { ctx.textAlign = 'center'; ctx.fillStyle = 'rgba(255,255,255,0.85)'; ctx.font = '600 ' + (fs * 1.1) + 'px -apple-system,Segoe UI,Roboto,sans-serif'; ctx.fillText('the ball left the region · restarting…', W / 2, H * 0.12); ctx.textAlign = 'left'; ctx.font = fs + 'px -apple-system,Segoe UI,Roboto,sans-serif'; }
    // energy bookkeeping
    var bw = Math.min(250 * k, W * 0.36), bh = 9 * k, bx = pad, by = H - pad - bh - 2 * k;
    var U = -omega(sim.u[0], sim.u[1]), E = -0.5 * sim.C, Umin = -OMW, tot = E - Umin;
    var fp = Math.max(0, Math.min(1, (U - Umin) / tot));
    panel(bx - 6 * k, by - fs * 2.7, bw + 12 * k, bh + fs * 2.7 + 10 * k, 0);
    ctx.fillStyle = '#e6e9ff'; ctx.font = '600 ' + fs + 'px -apple-system,Segoe UI,Roboto,sans-serif';
    ctx.fillText('C = 2Ω − v² = ' + (2 * omega(sim.u[0], sim.u[1]) - sim.u[2] * sim.u[2] - sim.u[3] * sim.u[3]).toFixed(4), bx, by - fs * 1.55);
    ctx.font = (fs * 0.92) + 'px -apple-system,Segoe UI,Roboto,sans-serif'; ctx.fillStyle = 'rgba(190,198,240,0.95)';
    ctx.fillText('always constant · height + speed trade off', bx, by - fs * 0.45);
    ctx.fillStyle = '#6b7bff'; ctx.fillRect(bx, by, bw * fp, bh);
    ctx.fillStyle = '#ffb454'; ctx.fillRect(bx + bw * fp, by, bw * (1 - fp), bh);
    ctx.strokeStyle = 'rgba(255,255,255,0.35)'; ctx.strokeRect(bx, by, bw, bh);
    // twin separation (log scale)
    if (wantTwin && sim.sep.length > 2) {
      var pw = Math.min(190 * k, W * 0.27), ph = 54 * k, px = W - pad - pw, py = pad;
      panel(px, py, pw, ph, 0);
      ctx.fillStyle = '#e6e9ff'; ctx.font = (fs * 0.95) + 'px -apple-system,Segoe UI,Roboto,sans-serif';
      var cur = sim.sep[sim.sep.length - 1];
      ctx.fillText('twin gap: ' + (cur < 0.01 ? cur.toExponential(1) : cur.toFixed(3)), px + 7 * k, py + fs * 1.15);
      var lo = -3.2, hi = 0.5, gx0 = px + 7 * k, gx1 = px + pw - 7 * k, gy0 = py + ph - 7 * k, gy1 = py + fs * 1.7;
      ctx.beginPath();
      for (var i = 0; i < sim.sep.length; i++) {
        var lg = Math.max(lo, Math.min(hi, Math.log(Math.max(sim.sep[i], 1e-9)) / Math.LN10));
        var xx = gx0 + (gx1 - gx0) * i / Math.max(1, sim.sep.length - 1), yy = gy0 - (gy0 - gy1) * (lg - lo) / (hi - lo);
        if (i) ctx.lineTo(xx, yy); else ctx.moveTo(xx, yy);
      }
      ctx.strokeStyle = '#ff7fe0'; ctx.lineWidth = 1.6 * k; ctx.stroke();
    }
  }
  function compose() {
    ctx.clearRect(0, 0, W, H);
    ctx.drawImage(sc, 0, 0);
    if (sim) {
      if (wantTwin) { drawTrail(sim.tw, '255,111,216', 2.0); }
      drawTrail(sim.tr, '109,243,255', 2.4);
      if (wantTwin) drawBall(sim.w, '255,111,216');
      drawBall(sim.u, '109,243,255');
    }
    drawHud();
  }

  /* ---------------- sizing, interaction, main loop ---------------- */
  function resize() {
    DPR = Math.min(2, window.devicePixelRatio || 1);
    var w = Math.max(320, stage.clientWidth), h = Math.round(w * 0.625);
    W = Math.round(w * DPR); H = Math.round(h * DPR);
    cv.width = sc.width = lay.width = W; cv.height = sc.height = lay.height = H;
    drawBg(); dirty = true;
  }
  var dragging = false, lx0 = 0, ly0 = 0, calm = 0;
  cv.addEventListener('pointerdown', function (e) { dragging = true; lx0 = e.clientX; ly0 = e.clientY; cv.setPointerCapture(e.pointerId); });
  cv.addEventListener('pointermove', function (e) {
    if (!dragging) return;
    cam.yaw -= (e.clientX - lx0) * 0.008; cam.pitch = Math.max(0.12, Math.min(1.4, cam.pitch + (e.clientY - ly0) * 0.006));
    lx0 = e.clientX; ly0 = e.clientY; dirty = true; coarse = true; calm = performance.now();
  });
  function endDrag() { dragging = false; calm = performance.now(); }
  cv.addEventListener('pointerup', endDrag); cv.addEventListener('pointercancel', endDrag);
  cv.addEventListener('wheel', function (e) {
    e.preventDefault(); cam.dist = Math.max(2.6, Math.min(9, cam.dist * Math.exp(e.deltaY * 0.001)));
    dirty = true; coarse = true; calm = performance.now();
  }, { passive: false });
  cv.addEventListener('dblclick', function () { cam.yaw = CAM0.yaw; cam.pitch = CAM0.pitch; cam.dist = CAM0.dist; dirty = true; });

  var muEl = q('.cr3-mu'), muVal = q('.cr3-muval');
  function applyMu(mu, preset) {
    muEl.value = mu; muVal.textContent = mu.toFixed(4);
    if (preset === 'pluto') { NAMES.primary = 'Pluto'; NAMES.secondary = 'Charon'; NAMES.pk = 'pluto'; }
    else { NAMES.primary = 'Earth'; NAMES.secondary = 'Moon'; NAMES.pk = 'earth'; }
    setMu(mu); launch(scenario);
    for (var pb = qa('.cr3-pre'), pk = 0; pk < pb.length; pk++) pb[pk].classList.toggle('on', Math.abs(parseFloat(pb[pk].getAttribute('data-mu')) - mu) < 0.0006);
  }
  muEl.addEventListener('input', function () { applyMu(parseFloat(muEl.value), Math.abs(parseFloat(muEl.value) - 0.1085) < 0.0006 ? 'pluto' : ''); });
  var pre = qa('.cr3-pre'), pi2;
  for (pi2 = 0; pi2 < pre.length; pi2++) (function (b) {
    b.addEventListener('click', function () { var m = parseFloat(b.getAttribute('data-mu')); applyMu(m, m === 0.1085 ? 'pluto' : ''); });
  })(pre[pi2]);
  var scb = qa('.cr3-sc');
  for (pi2 = 0; pi2 < scb.length; pi2++) (function (b) { b.addEventListener('click', function () { launch(b.getAttribute('data-sc')); }); })(scb[pi2]);
  q('.cr3-twin').addEventListener('change', function (e) { wantTwin = e.target.checked; if (wantTwin) resetTwin(); setNote(); });
  q('.cr3-speed').addEventListener('input', function (e) { speed = parseFloat(e.target.value); });
  q('.cr3-pause').addEventListener('click', function (e) { paused = !paused; e.target.textContent = paused ? 'Play' : 'Pause'; });
  q('.cr3-spin').addEventListener('click', function (e) { spin = !spin; e.target.classList.toggle('on', spin); });

  var visible = true, stopped = false, raf = 0, last = performance.now(), miss = 0;
  if (window.IntersectionObserver) new IntersectionObserver(function (en) { visible = en[0].isIntersecting; last = performance.now(); }).observe(stage);
  if (window.ResizeObserver) new ResizeObserver(function () { resize(); }).observe(stage);
  if (typeof invalidation !== 'undefined') invalidation.then(function () { stopped = true; cancelAnimationFrame(raf); });

  function frame(now) {
    if (stopped) return;
    raf = requestAnimationFrame(frame);
    if (!root.isConnected) { if (++miss > 600) stopped = true; return; }
    miss = 0;
    var dt = Math.min(0.05, (now - last) / 1000); last = now;
    if (!visible) return;
    if (spin && !dragging) { cam.yaw += dt * 0.25; dirty = true; coarse = true; calm = performance.now(); }
    if (!paused) stepSim(dt);
    if (coarse && !dragging && !spin && performance.now() - calm > 180) { coarse = false; dirty = true; }
    if (dirty) renderScene();
    compose();
  }

  resize(); applyMu(0.15, '');
  raf = requestAnimationFrame(frame);
})();
</script>
</div>
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
DifferentialEquations = "0c46a032-eb83-5123-abaf-570d42b7fbaa"
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"

[compat]
DifferentialEquations = "~8.1.1"
Plots = "~1.41.7"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.3"
manifest_format = "2.1"
project_hash = "e6a1aa521d344eba45fdf7d882de076ea2670b99"

[[deps.ADTypes]]
deps = ["PrecompileTools"]
git-tree-sha1 = "629de23e1c16911b439dabd2303c08af9575b226"
registries = "General"
uuid = "47edcb42-4c32-4615-8424-f2b9edc5f35b"
version = "1.24.0"

    [deps.ADTypes.extensions]
    ADTypesChainRulesCoreExt = "ChainRulesCore"
    ADTypesConstructionBaseExt = "ConstructionBase"
    ADTypesEnzymeCoreExt = "EnzymeCore"

    [deps.ADTypes.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    ConstructionBase = "187b0558-2788-49d3-abe0-74a17ed4e7c9"
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"

[[deps.AMD]]
deps = ["LinearAlgebra", "SparseArrays", "SuiteSparse_jll"]
git-tree-sha1 = "344f3d221a6bee75925b5c97a30cfd870f12a138"
registries = "General"
uuid = "14f7f29c-3bd6-536c-9a0b-7339e30b5a3e"
version = "0.5.4"

[[deps.AbstractPlutoDingetjes]]
git-tree-sha1 = "e71ee7b4aa06b045259a7d6101e1cb45ad140bce"
registries = "General"
uuid = "6e696c72-6542-2067-7265-42206c756150"
version = "1.4.1"

[[deps.Accessors]]
deps = ["CompositionsBase", "ConstructionBase", "Dates", "InverseFunctions", "MacroTools"]
git-tree-sha1 = "7063ad1083578215c7c4bf410368150abe8d5524"
registries = "General"
uuid = "7d9f7c33-5ae7-4f3b-8dc6-eff91059b697"
version = "0.1.45"

    [deps.Accessors.extensions]
    AxisKeysExt = "AxisKeys"
    IntervalSetsExt = "IntervalSets"
    LinearAlgebraExt = "LinearAlgebra"
    StaticArraysExt = "StaticArrays"
    StructArraysExt = "StructArrays"
    TestExt = "Test"
    UnitfulExt = "Unitful"

    [deps.Accessors.weakdeps]
    AxisKeys = "94b1ba4f-4ee9-5380-92f1-94cde586c3c5"
    IntervalSets = "8197267c-284f-5f27-9208-e0e47529a953"
    LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    StructArrays = "09ab397b-f2b6-538f-b94a-2f83cf4a842a"
    Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[[deps.Adapt]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "dee8388a9bec89c8713ad176f96960ae2f98598a"
registries = "General"
uuid = "79e6a3ab-5dfb-504d-930d-738a2a938a0e"
version = "4.7.4"

    [deps.Adapt.extensions]
    AdaptSparseArraysExt = "SparseArrays"
    AdaptStaticArraysExt = "StaticArrays"

    [deps.Adapt.weakdeps]
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

[[deps.AliasTables]]
deps = ["PtrArrays", "Random"]
git-tree-sha1 = "9876e1e164b144ca45e9e3198d0b689cadfed9ff"
registries = "General"
uuid = "66dad0bd-aa9a-41b7-9441-69ab47430ed8"
version = "1.1.3"

[[deps.ArgTools]]
uuid = "0dad84c5-d112-42e6-8d28-ef12dabb789f"
version = "1.1.2"

[[deps.ArrayInterface]]
deps = ["Adapt", "LinearAlgebra"]
git-tree-sha1 = "1aec1ff0dcaa83a484e7f72097562fa3102c6722"
registries = "General"
uuid = "4fba245c-0d91-5ea0-9b3e-6abc04ee57a9"
version = "7.30.2"

    [deps.ArrayInterface.extensions]
    ArrayInterfaceAMDGPUExt = "AMDGPU"
    ArrayInterfaceBandedMatricesExt = "BandedMatrices"
    ArrayInterfaceBlockBandedMatricesExt = "BlockBandedMatrices"
    ArrayInterfaceCUDAExt = "CUDA"
    ArrayInterfaceCUDSSExt = ["CUDSS", "CUDA"]
    ArrayInterfaceChainRulesCoreExt = "ChainRulesCore"
    ArrayInterfaceChainRulesExt = "ChainRules"
    ArrayInterfaceFillArraysExt = "FillArrays"
    ArrayInterfaceGPUArraysCoreExt = "GPUArraysCore"
    ArrayInterfaceGPUArraysCoreTrackerExt = ["GPUArraysCore", "Tracker"]
    ArrayInterfaceMetalExt = "Metal"
    ArrayInterfaceReverseDiffExt = "ReverseDiff"
    ArrayInterfaceSparseArraysExt = "SparseArrays"
    ArrayInterfaceStaticArraysCoreExt = "StaticArraysCore"
    ArrayInterfaceTrackerExt = "Tracker"

    [deps.ArrayInterface.weakdeps]
    AMDGPU = "21141c5a-9bdb-4563-92ae-f87d6854732e"
    BandedMatrices = "aae01518-5342-5314-be14-df237901396f"
    BlockBandedMatrices = "ffab5731-97b5-5995-9138-79e8c1846df0"
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    CUDSS = "45b445bb-4962-46a0-9369-b4df9d0f772e"
    ChainRules = "082447d4-558c-5d27-93f4-14fc19e9eca2"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    FillArrays = "1a297f60-69ca-5386-bcde-b61e274b549b"
    GPUArraysCore = "46192b85-c4d5-4398-a991-12ede77f4527"
    Metal = "dde4c033-4e86-420c-a63e-0dd931031962"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArraysCore = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"

[[deps.Artifacts]]
uuid = "56f22d72-fd6d-98f1-02f0-08ddc0907c33"
version = "1.11.0"

[[deps.Base64]]
uuid = "2a0f44e3-6c83-55bd-87e4-b1978d98bd5f"
version = "1.11.0"

[[deps.BinaryHeaps]]
deps = ["PrecompileTools"]
git-tree-sha1 = "0adb6d8d0a4bae93a07d79c8d59eaf617f4c59da"
registries = "General"
uuid = "b2a6c25c-c996-4615-94ab-6e519ffb8690"
version = "1.1.0"

[[deps.BracketingNonlinearSolve]]
deps = ["CommonSolve", "ConcreteStructs", "NonlinearSolveBase", "PrecompileTools", "Reexport", "SciMLBase", "SciMLLogging"]
git-tree-sha1 = "b1b04c236ff7ed92e69d64b620448b3da00933d4"
registries = "General"
uuid = "70df07ce-3d50-431d-a3e7-ca6ddb60ac1e"
version = "1.12.8"

    [deps.BracketingNonlinearSolve.extensions]
    BracketingNonlinearSolveChainRulesCoreExt = ["ChainRulesCore", "ForwardDiff"]
    BracketingNonlinearSolveForwardDiffExt = "ForwardDiff"

    [deps.BracketingNonlinearSolve.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"

[[deps.Bzip2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1b96ea4a01afe0ea4090c5c8039690672dd13f2e"
registries = "General"
uuid = "6e34b625-4abd-537c-b88f-471c36dfa7a0"
version = "1.0.9+0"

[[deps.Cairo_jll]]
deps = ["Artifacts", "Bzip2_jll", "CompilerSupportLibraries_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "JLLWrappers", "Libdl", "Pixman_jll", "Xorg_libXext_jll", "Xorg_libXrender_jll", "Zlib_jll", "libpng_jll"]
git-tree-sha1 = "7b841680738c19948120f6e4cf8d0200518bd564"
registries = "General"
uuid = "83423d85-b0ee-5818-9007-b63ccbeb887a"
version = "1.18.8+0"

[[deps.ColorSchemes]]
deps = ["ColorTypes", "ColorVectorSpace", "Colors", "FixedPointNumbers", "PrecompileTools", "Random"]
git-tree-sha1 = "b0fd3f56fa442f81e0a47815c92245acfaaa4e34"
registries = "General"
uuid = "35d6a980-a343-548e-a6ea-1d62b119f2f4"
version = "3.31.0"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "a7cf827a79b378a381e31e5c7feca853ec19cb94"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.4"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

[[deps.ColorVectorSpace]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Requires", "Statistics", "TensorCore"]
git-tree-sha1 = "8b3b6f87ce8f65a2b4f857528fd8d70086cd72b1"
registries = "General"
uuid = "c3611d14-8923-5661-9e6a-0046d554d3a4"
version = "0.11.0"
weakdeps = ["SpecialFunctions"]

    [deps.ColorVectorSpace.extensions]
    SpecialFunctionsExt = "SpecialFunctions"

[[deps.Colors]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Reexport"]
git-tree-sha1 = "a633156e74096f90b3b5e833529292b651b5671a"
registries = "General"
uuid = "5ae59095-9a9b-59fe-a467-6f913c188581"
version = "0.13.3"

[[deps.CommonSolve]]
deps = ["PrecompileTools"]
git-tree-sha1 = "6c389fa857f6ca5a95474b52a52023fd77f24cb7"
registries = "General"
uuid = "38540f10-b2f7-11e9-35d8-d573e4eb0ff2"
version = "0.2.14"

[[deps.CommonSubexpressions]]
deps = ["MacroTools"]
git-tree-sha1 = "cda2cfaebb4be89c9084adaca7dd7333369715c5"
registries = "General"
uuid = "bbf7d656-a473-5ed7-a52c-81e309532950"
version = "0.3.1"

[[deps.Compat]]
deps = ["TOML", "UUIDs"]
git-tree-sha1 = "9d8a54ce4b17aa5bdce0ea5c34bc5e7c340d16ad"
registries = "General"
uuid = "34da2185-b29b-5c13-b0c7-acf172513d20"
version = "4.18.1"
weakdeps = ["Dates", "LinearAlgebra"]

    [deps.Compat.extensions]
    CompatLinearAlgebraExt = "LinearAlgebra"

[[deps.CompilerSupportLibraries_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "e66e0078-7015-5450-92f7-15fbd957f2ae"
version = "1.5.5+2"

[[deps.CompositionsBase]]
git-tree-sha1 = "802bb88cd69dfd1509f6670416bd4434015693ad"
registries = "General"
uuid = "a33af91c-f02d-484b-be07-31d278c5ca2b"
version = "0.1.2"
weakdeps = ["InverseFunctions"]

    [deps.CompositionsBase.extensions]
    CompositionsBaseInverseFunctionsExt = "InverseFunctions"

[[deps.ConcreteStructs]]
deps = ["PrecompileTools"]
git-tree-sha1 = "a72c3b5ce6d2a477f55b5c9b8756e91e695c67f6"
registries = "General"
uuid = "2569d6c7-a4a2-43d3-a901-331e8e4be471"
version = "0.2.8"

[[deps.ConstructionBase]]
git-tree-sha1 = "b4b092499347b18a015186eae3042f72267106cb"
registries = "General"
uuid = "187b0558-2788-49d3-abe0-74a17ed4e7c9"
version = "1.6.0"

    [deps.ConstructionBase.extensions]
    ConstructionBaseIntervalSetsExt = "IntervalSets"
    ConstructionBaseLinearAlgebraExt = "LinearAlgebra"
    ConstructionBaseStaticArraysExt = "StaticArrays"

    [deps.ConstructionBase.weakdeps]
    IntervalSets = "8197267c-284f-5f27-9208-e0e47529a953"
    LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

[[deps.Contour]]
git-tree-sha1 = "439e35b0b36e2e5881738abc8857bd92ad6ff9a8"
registries = "General"
uuid = "d38c429a-6771-53c6-b99e-75d170b6e991"
version = "0.6.3"

[[deps.Crayons]]
git-tree-sha1 = "54b76cbb40d9a0f5368c880725b2f141da77c94f"
registries = "General"
uuid = "a8cc5b0e-0ffa-5ad4-8c14-923d3ee1735f"
version = "4.2.0"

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

[[deps.DataValueInterfaces]]
git-tree-sha1 = "bfc1187b79289637fa0ef6d4436ebdfe6905cbd6"
registries = "General"
uuid = "e2d170a0-9d28-54be-80f0-106bbe20a464"
version = "1.0.0"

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

[[deps.DiffEqBase]]
deps = ["ArrayInterface", "BracketingNonlinearSolve", "ConcreteStructs", "DocStringExtensions", "FastBroadcast", "FastClosures", "FastPower", "FunctionWrappers", "FunctionWrappersWrappers", "LinearAlgebra", "Logging", "Markdown", "MuladdMacro", "PrecompileTools", "Printf", "RecursiveArrayTools", "Reexport", "RespecializeParams", "SciMLBase", "SciMLLogging", "SciMLOperators", "SciMLStructures", "Setfield", "StaticArraysCore", "SymbolicIndexingInterface", "TruncatedStacktraces"]
git-tree-sha1 = "87a851d87d4a1ea5dae17f349aad2ade9a587f08"
registries = "General"
uuid = "2b5f629d-d688-5b77-993f-72d75c75574e"
version = "7.21.4"

    [deps.DiffEqBase.extensions]
    DiffEqBaseCUDAExt = "CUDA"
    DiffEqBaseChainRulesCoreExt = "ChainRulesCore"
    DiffEqBaseDynamicQuantitiesExt = "DynamicQuantities"
    DiffEqBaseEnzymeExt = ["ChainRulesCore", "Enzyme"]
    DiffEqBaseFlexUnitsExt = "FlexUnits"
    DiffEqBaseForwardDiffExt = ["ForwardDiff"]
    DiffEqBaseGTPSAExt = "GTPSA"
    DiffEqBaseGeneralizedGeneratedExt = "GeneralizedGenerated"
    DiffEqBaseMPIExt = "MPI"
    DiffEqBaseMeasurementsExt = "Measurements"
    DiffEqBaseMonteCarloMeasurementsExt = "MonteCarloMeasurements"
    DiffEqBaseMooncakeExt = "Mooncake"
    DiffEqBaseReverseDiffExt = "ReverseDiff"
    DiffEqBaseSparseArraysExt = "SparseArrays"
    DiffEqBaseTrackerExt = "Tracker"
    DiffEqBaseUnitfulExt = "Unitful"

    [deps.DiffEqBase.weakdeps]
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    Distributions = "31c24e10-a181-5473-b8eb-7969acd0382f"
    DynamicQuantities = "06fc5a27-2a28-4c7c-a15d-362465fb6821"
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    FlexUnits = "76e01b6b-c995-4ce6-8559-91e72a3d4e95"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    GTPSA = "b27dd330-f138-47c5-815b-40db9dd9b6e8"
    GeneralizedGenerated = "6b9d7cbe-bcb9-11e9-073f-15a7a543e2eb"
    MPI = "da04e1cc-30fd-572f-bb4f-1f8673147195"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    MonteCarloMeasurements = "0987c9cc-fe09-11e8-30f0-b96dd679fdca"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[[deps.DiffResults]]
deps = ["StaticArraysCore"]
git-tree-sha1 = "782dd5f4561f5d267313f23853baaaa4c52ea621"
registries = "General"
uuid = "163ba53b-c6d8-5494-b064-1a9d43ac40c5"
version = "1.1.0"

[[deps.DiffRules]]
deps = ["IrrationalConstants", "LogExpFunctions", "NaNMath", "Random", "SpecialFunctions"]
git-tree-sha1 = "79a2aca180a85c690c58a020d47b426954b590f8"
registries = "General"
uuid = "b552c78f-8df3-52c6-915a-8e097449b14b"
version = "1.16.0"

[[deps.DifferentialEquations]]
deps = ["OrdinaryDiffEq", "PrecompileTools", "Reexport", "SciMLBase"]
git-tree-sha1 = "d167917674ca92bbf51b56a3e00d019792695110"
registries = "General"
uuid = "0c46a032-eb83-5123-abaf-570d42b7fbaa"
version = "8.1.1"

[[deps.DifferentiationInterface]]
deps = ["ADTypes", "LinearAlgebra"]
git-tree-sha1 = "0693d8b0a4608ff289d228ab4c598df5894845cd"
registries = "General"
uuid = "a0c0ee7d-e4b9-4e03-894e-1c5f64a51d63"
version = "0.7.21"

    [deps.DifferentiationInterface.extensions]
    DifferentiationInterfaceChainRulesCoreExt = "ChainRulesCore"
    DifferentiationInterfaceDiffractorExt = "Diffractor"
    DifferentiationInterfaceEnzymeExt = ["EnzymeCore", "Enzyme"]
    DifferentiationInterfaceFastDifferentiationExt = "FastDifferentiation"
    DifferentiationInterfaceFiniteDiffExt = "FiniteDiff"
    DifferentiationInterfaceFiniteDifferencesExt = "FiniteDifferences"
    DifferentiationInterfaceForwardDiffExt = ["ForwardDiff", "DiffResults"]
    DifferentiationInterfaceGPUArraysCoreExt = ["GPUArraysCore", "Adapt"]
    DifferentiationInterfaceGTPSAExt = "GTPSA"
    DifferentiationInterfaceHyperHessiansExt = "HyperHessians"
    DifferentiationInterfaceMooncakeExt = "Mooncake"
    DifferentiationInterfacePolyesterForwardDiffExt = ["PolyesterForwardDiff", "ForwardDiff", "DiffResults"]
    DifferentiationInterfaceReverseDiffExt = ["ReverseDiff", "DiffResults"]
    DifferentiationInterfaceSparseArraysExt = "SparseArrays"
    DifferentiationInterfaceSparseConnectivityTracerExt = "SparseConnectivityTracer"
    DifferentiationInterfaceSparseMatrixColoringsExt = "SparseMatrixColorings"
    DifferentiationInterfaceStaticArraysExt = "StaticArrays"
    DifferentiationInterfaceSymbolicsExt = "Symbolics"
    DifferentiationInterfaceTrackerExt = "Tracker"
    DifferentiationInterfaceZygoteExt = ["Zygote", "ForwardDiff"]

    [deps.DifferentiationInterface.weakdeps]
    Adapt = "79e6a3ab-5dfb-504d-930d-738a2a938a0e"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    DiffResults = "163ba53b-c6d8-5494-b064-1a9d43ac40c5"
    Diffractor = "9f5e2b26-1114-432f-b630-d3fe2085c51c"
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    FastDifferentiation = "eb9bf01b-bf85-4b60-bf87-ee5de06c00be"
    FiniteDiff = "6a86dc24-6348-571c-b903-95158fe2bd41"
    FiniteDifferences = "26cc04aa-876d-5657-8c51-4c34ba976000"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    GPUArraysCore = "46192b85-c4d5-4398-a991-12ede77f4527"
    GTPSA = "b27dd330-f138-47c5-815b-40db9dd9b6e8"
    HyperHessians = "06b494a0-c8e0-40cc-ad32-d99506a00a6c"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    PolyesterForwardDiff = "98d1487c-24ca-40b6-b7ab-df2af84e126b"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    SparseConnectivityTracer = "9f842d2f-2579-4b1d-911e-f412cf18a3f5"
    SparseMatrixColorings = "0a514795-09f3-496d-8182-132a7b665d35"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    Symbolics = "0c5d862f-8b57-4792-8d23-62f2024744c7"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"
    Zygote = "e88e6eb3-aa80-5325-afca-941959d7151f"

[[deps.Distributed]]
deps = ["Random", "Serialization", "Sockets"]
uuid = "8ba89e20-285c-5b6f-9357-94700520ee1b"
version = "1.11.0"

[[deps.DocStringExtensions]]
git-tree-sha1 = "7442a5dfe1ebb773c29cc2962a8980f47221d76c"
registries = "General"
uuid = "ffbed154-4ef7-542d-bbb7-c09d3a79fcae"
version = "0.9.5"

[[deps.Downloads]]
deps = ["ArgTools", "FileWatching", "LibCURL", "NetworkOptions"]
uuid = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
version = "1.7.0"

[[deps.EnumX]]
git-tree-sha1 = "c49898e8438c828577f04b92fc9368c388ac783c"
registries = "General"
uuid = "4e289a0a-7415-4d19-859d-a7e5c4648b56"
version = "1.0.7"

[[deps.EnzymeCore]]
git-tree-sha1 = "156ede9181d50b3b21b74d98a7edb08bc7bbdbf1"
registries = "General"
uuid = "f151be2c-9106-41f4-ab19-57ee4f262869"
version = "0.8.23"

    [deps.EnzymeCore.extensions]
    AdaptExt = "Adapt"
    EnzymeCoreChainRulesCoreExt = "ChainRulesCore"

    [deps.EnzymeCore.weakdeps]
    Adapt = "79e6a3ab-5dfb-504d-930d-738a2a938a0e"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"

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

[[deps.ExprTools]]
git-tree-sha1 = "d2e49e7efd29719d6f28b891b0e0e159daa9d2b4"
registries = "General"
uuid = "e2ba6199-217a-4e67-a87a-7c52f15ade04"
version = "0.1.11"

[[deps.FFMPEG]]
deps = ["FFMPEG_jll"]
git-tree-sha1 = "7bd13840b4148949e290748071bbe6826b3eabcd"
registries = "General"
uuid = "c87230d0-a227-11e9-1b43-d7ebe4e7570a"
version = "0.4.6"

[[deps.FFMPEG_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "JLLWrappers", "LAME_jll", "Libdl", "Ogg_jll", "OpenSSL_jll", "Opus_jll", "PCRE2_jll", "Zlib_jll", "libaom_jll", "libass_jll", "libfdk_aac_jll", "libva_jll", "libvorbis_jll", "x264_jll", "x265_jll"]
git-tree-sha1 = "d9d3cd382f2c999f684e6bfa4039fcc16c153b6f"
registries = "General"
uuid = "b22a6f82-2f65-5046-a5b2-351ab43fb4e5"
version = "9.0.2+0"

[[deps.FastBroadcast]]
deps = ["ArrayInterface", "LinearAlgebra", "PrecompileTools"]
git-tree-sha1 = "b90aee4f191474eeda3dfa0cb588635f80820cf1"
registries = "General"
uuid = "7034ab61-46d4-4ed7-9d0f-46aef9175898"
version = "1.5.0"

    [deps.FastBroadcast.extensions]
    FastBroadcastPolyesterExt = "Polyester"
    FastBroadcastStaticExt = "Static"
    FixedSizeArraysExt = "FixedSizeArrays"

    [deps.FastBroadcast.weakdeps]
    FixedSizeArrays = "3821ddf9-e5b5-40d5-8e25-6813ab96b5e2"
    Polyester = "f517fe37-dbe3-4b94-8317-1923a5111588"
    Static = "aedffcd0-7271-4cad-89d0-dc628f76c6d3"

[[deps.FastClosures]]
git-tree-sha1 = "acebe244d53ee1b461970f8910c235b259e772ef"
registries = "General"
uuid = "9aa1b823-49e4-5ca5-8b0f-3971ec8bab6a"
version = "0.3.2"

[[deps.FastPower]]
deps = ["PrecompileTools"]
git-tree-sha1 = "a6bcbd090fc6b6f022fc0ad96f77ba31b9577282"
registries = "General"
uuid = "a4df4552-cc26-4903-aec0-212e50a0e84b"
version = "1.5.1"

    [deps.FastPower.extensions]
    FastPowerEnzymeExt = "Enzyme"
    FastPowerForwardDiffExt = "ForwardDiff"
    FastPowerMeasurementsExt = "Measurements"
    FastPowerMonteCarloMeasurementsExt = "MonteCarloMeasurements"
    FastPowerMooncakeExt = "Mooncake"
    FastPowerReverseDiffExt = "ReverseDiff"
    FastPowerTrackerExt = "Tracker"

    [deps.FastPower.weakdeps]
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    MonteCarloMeasurements = "0987c9cc-fe09-11e8-30f0-b96dd679fdca"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"

[[deps.FileWatching]]
uuid = "7b1f6079-737a-58dc-b8bc-7a2ca5c1b5ee"
version = "1.11.0"

[[deps.FindFirstFunctions]]
deps = ["PrecompileTools"]
git-tree-sha1 = "93eb9afa3a53b29d8a49714b83878225402b3281"
registries = "General"
uuid = "64ca27bc-2ba2-4a57-88aa-44e436879224"
version = "3.4.1"

    [deps.FindFirstFunctions.extensions]
    FindFirstFunctionsEnzymeCoreExt = "EnzymeCore"
    FindFirstFunctionsMooncakeExt = "Mooncake"

    [deps.FindFirstFunctions.weakdeps]
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"

[[deps.FiniteDiff]]
deps = ["ArrayInterface", "LinearAlgebra", "Setfield"]
git-tree-sha1 = "5031f23e040bf17082e5b52422d77b5e844eefb1"
registries = "General"
uuid = "6a86dc24-6348-571c-b903-95158fe2bd41"
version = "2.33.0"

    [deps.FiniteDiff.extensions]
    FiniteDiffBandedMatricesExt = "BandedMatrices"
    FiniteDiffBlockBandedMatricesExt = "BlockBandedMatrices"
    FiniteDiffSparseArraysExt = "SparseArrays"
    FiniteDiffStaticArraysExt = "StaticArrays"

    [deps.FiniteDiff.weakdeps]
    BandedMatrices = "aae01518-5342-5314-be14-df237901396f"
    BlockBandedMatrices = "ffab5731-97b5-5995-9138-79e8c1846df0"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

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

[[deps.ForwardDiff]]
deps = ["CommonSubexpressions", "DiffResults", "DiffRules", "LinearAlgebra", "LogExpFunctions", "NaNMath", "Preferences", "Printf", "Random", "SpecialFunctions"]
git-tree-sha1 = "3b0f72e2ffef1a139ac450725c9ecd01c0a3c050"
registries = "General"
uuid = "f6369f11-7733-5829-9624-2563aa707210"
version = "1.4.6"

    [deps.ForwardDiff.extensions]
    ForwardDiffStaticArraysExt = "StaticArrays"

    [deps.ForwardDiff.weakdeps]
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"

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

[[deps.FunctionWrappers]]
git-tree-sha1 = "d62485945ce5ae9c0c48f124a84998d755bae00e"
registries = "General"
uuid = "069b7b12-0de2-55c6-9aab-29f3d0a68a2e"
version = "1.1.3"

[[deps.FunctionWrappersWrappers]]
deps = ["FunctionWrappers", "PrecompileTools", "SciMLPublic"]
git-tree-sha1 = "2bcce3ad6f6977d617928d7707fdc86ac83cce03"
registries = "General"
uuid = "77dc65aa-8811-40c2-897b-53d922fa7daf"
version = "1.13.0"

    [deps.FunctionWrappersWrappers.extensions]
    FunctionWrappersWrappersEnzymeExt = ["Enzyme", "EnzymeCore"]
    FunctionWrappersWrappersMooncakeExt = "Mooncake"

    [deps.FunctionWrappersWrappers.weakdeps]
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"

[[deps.Future]]
deps = ["Random"]
uuid = "9fa8497b-333b-5362-9e8d-4d0656e87820"
version = "1.11.0"

[[deps.GLFW_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Libglvnd_jll", "Xorg_libXcursor_jll", "Xorg_libXi_jll", "Xorg_libXinerama_jll", "Xorg_libXrandr_jll", "libdecor_jll", "xkbcommon_jll"]
git-tree-sha1 = "64bbbb7d1499297751b536dd39c58b20750ab1db"
registries = "General"
uuid = "0656b61e-2033-5cc2-a64a-77c0f6c09b89"
version = "3.5.1+0"

[[deps.GPUArraysCore]]
deps = ["Adapt"]
git-tree-sha1 = "0b2b3e8b8fb7c1f5ddbf498be2eb2b3b37c9c0ed"
registries = "General"
uuid = "46192b85-c4d5-4398-a991-12ede77f4527"
version = "0.2.1"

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

[[deps.IntelOpenMP_jll]]
deps = ["Artifacts", "JLLWrappers", "LazyArtifacts", "Libdl"]
git-tree-sha1 = "ec1debd61c300961f98064cfb21287613ad7f303"
registries = "General"
uuid = "1d5cc7b8-4909-519e-a0f8-d0f5ad9712d0"
version = "2025.2.0+0"

[[deps.InteractiveUtils]]
deps = ["Markdown"]
uuid = "b77e0a4c-d291-57a0-90e8-8db25a27a240"
version = "1.11.0"

[[deps.InverseFunctions]]
git-tree-sha1 = "a779299d77cd080bf77b97535acecd73e1c5e5cb"
registries = "General"
uuid = "3587e190-3f89-42d0-90ee-14403ec27112"
version = "0.1.17"
weakdeps = ["Dates", "Test"]

    [deps.InverseFunctions.extensions]
    InverseFunctionsDatesExt = "Dates"
    InverseFunctionsTestExt = "Test"

[[deps.IrrationalConstants]]
git-tree-sha1 = "b2d91fe939cae05960e760110b328288867b5758"
registries = "General"
uuid = "92d709cd-6900-40b7-9082-c6be49f344b6"
version = "0.2.6"

[[deps.IteratorInterfaceExtensions]]
git-tree-sha1 = "a3f24677c21f5bbe9d2a714f95dcd58337fb2856"
registries = "General"
uuid = "82899510-4779-5014-852e-03e436cf321d"
version = "1.0.0"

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

[[deps.Krylov]]
deps = ["LinearAlgebra", "Printf", "SparseArrays"]
git-tree-sha1 = "e0574e7e2cd5c40d9a6ae444511fbadd51afbf30"
registries = "General"
uuid = "ba0b0d4f-ebba-5204-a429-3ac8c609bfb7"
version = "0.10.11"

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

[[deps.LHLFactorization]]
deps = ["LinearAlgebra", "PrecompileTools"]
git-tree-sha1 = "51d99d9892d0f95b4c9d4d7310785971f2d48298"
registries = "General"
uuid = "2faa5264-e118-4071-8864-e10559f68c7c"
version = "2.2.2"

    [deps.LHLFactorization.extensions]
    LHLFactorizationPolyesterExt = "Polyester"
    LHLFactorizationSparseExt = ["PureKLU", "SparseArrays"]

    [deps.LHLFactorization.weakdeps]
    Polyester = "f517fe37-dbe3-4b94-8317-1923a5111588"
    PureKLU = "0c0d3e7f-3a8b-4f7e-b6f1-9a4d2e7c1f01"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"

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

[[deps.LazyArtifacts]]
deps = ["Artifacts", "Pkg"]
uuid = "4af54fe1-eca0-43a8-85a7-787d91b784e3"
version = "1.11.0"

[[deps.LibCURL]]
deps = ["LibCURL_jll", "MozillaCACerts_jll"]
uuid = "b27032c2-a3e7-50c8-80cd-2d36dbcbfd21"
version = "1.0.0"

[[deps.LibCURL_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "Zlib_jll", "Zstd_jll", "nghttp2_jll"]
uuid = "deac9b47-8bc7-5906-a0fe-35ac56dc84c0"
version = "8.22.0+0"

[[deps.LibGit2]]
deps = ["LibGit2_jll", "NetworkOptions", "Printf", "SHA"]
uuid = "76f85450-5226-5b5a-8eaa-529ad045b433"
version = "1.11.0"

[[deps.LibGit2_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "LibSSH2_jll", "Libdl", "OpenSSL_jll", "PCRE2_jll", "Zlib_jll"]
uuid = "e37daf67-58a4-590a-8e99-b0245dd2ffc5"
version = "1.9.7+0"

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

[[deps.LineSearch]]
deps = ["ADTypes", "CommonSolve", "ConcreteStructs", "FastClosures", "LinearAlgebra", "MaybeInplace", "PrecompileTools", "SciMLBase", "SciMLJacobianOperators", "StaticArraysCore"]
git-tree-sha1 = "678bdf03a97059e018401d4482385548d61a3c73"
registries = "General"
uuid = "87fe0de2-c867-4266-b59a-2f0a94fc965b"
version = "0.1.19"

    [deps.LineSearch.extensions]
    LineSearchLineSearchesExt = "LineSearches"

    [deps.LineSearch.weakdeps]
    LineSearches = "d3d80556-e9d4-5f37-9878-2ab0fcc64255"

[[deps.LinearAlgebra]]
deps = ["Libdl", "OpenBLAS_jll", "libblastrampoline_jll"]
uuid = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
version = "1.13.0"

[[deps.LinearSolve]]
deps = ["AMD", "ArrayInterface", "ConcreteStructs", "DocStringExtensions", "EnumX", "GPUArraysCore", "InteractiveUtils", "Krylov", "LHLFactorization", "Libdl", "LinearAlgebra", "MKL_jll", "Markdown", "OpenBLAS_jll", "PrecompileTools", "Preferences", "PureKLU", "RecursiveArrayTools", "Reexport", "SciMLBase", "SciMLLogging", "SciMLOperators", "SciMLStructures", "Setfield", "SparseArrays", "SparseColumnPivotedQR", "StaticArraysCore"]
git-tree-sha1 = "308c25a9f0606d5f17770e21dc485fcac7df62cf"
registries = "General"
uuid = "7ed4a6bd-45f5-4d41-b270-4a48e9bafcae"
version = "5.18.2"

    [deps.LinearSolve.extensions]
    LinearSolveAMDGPUExt = "AMDGPU"
    LinearSolveAMGXExt = ["AMGX", "CUDA"]
    LinearSolveAlgebraicMultigridExt = "AlgebraicMultigrid"
    LinearSolveArnoldiMethodExt = "ArnoldiMethod"
    LinearSolveArpackExt = "Arpack"
    LinearSolveBLISExt = ["blis_jll", "LAPACK_jll"]
    LinearSolveBandedMatricesExt = "BandedMatrices"
    LinearSolveBlockDiagonalsExt = "BlockDiagonals"
    LinearSolveCKTSOExt = "CKTSO"
    LinearSolveCUDAExt = ["cuSOLVER"]
    LinearSolveCUDSSExt = "CUDSS"
    LinearSolveCUSOLVERRFExt = "CUSOLVERRF"
    LinearSolveChainRulesCoreExt = "ChainRulesCore"
    LinearSolveCliqueTreesExt = "CliqueTrees"
    LinearSolveConjugateGradientsExt = "ConjugateGradients"
    LinearSolveElementalExt = "Elemental"
    LinearSolveEnzymeExt = "EnzymeCore"
    LinearSolveFastAlmostBandedMatricesExt = "FastAlmostBandedMatrices"
    LinearSolveFastLapackInterfaceExt = "FastLapackInterface"
    LinearSolveForwardDiffExt = "ForwardDiff"
    LinearSolveGinkgoExt = "Ginkgo"
    LinearSolveHSLExt = "HSL"
    LinearSolveHYPREExt = "HYPRE"
    LinearSolveIterativeSolversExt = "IterativeSolvers"
    LinearSolveJacobiDavidsonExt = "JacobiDavidson"
    LinearSolveKernelAbstractionsExt = "KernelAbstractions"
    LinearSolveKrylovKitExt = "KrylovKit"
    LinearSolveMUMPSExt = "MUMPS"
    LinearSolveMetalExt = "Metal"
    LinearSolveMooncakeExt = "Mooncake"
    LinearSolvePETScExt = ["PETSc", "SparseMatricesCSR"]
    LinearSolvePETScMPIExt = ["PETSc", "PartitionedArrays", "SparseMatricesCSR"]
    LinearSolveParUExt = "ParU_jll"
    LinearSolvePardisoExt = "Pardiso"
    LinearSolvePartitionedSolversExt = ["PartitionedArrays", "PartitionedSolvers"]
    LinearSolvePureUMFPACKExt = "PureUMFPACK"
    LinearSolveReactantExt = "Reactant"
    LinearSolveRecursiveFactorizationExt = ["RecursiveFactorization", "TriangularSolve"]
    LinearSolveSLATEExt = "SLATE_jll"
    LinearSolveSTRUMPACKExt = "STRUMPACK_jll"
    LinearSolveSparspakExt = "Sparspak"
    LinearSolveSpecializingFactorizationsExt = "SpecializingFactorizations"
    LinearSolveSuperLUDISTExt = "SuperLUDIST"

    [deps.LinearSolve.weakdeps]
    AMDGPU = "21141c5a-9bdb-4563-92ae-f87d6854732e"
    AMGX = "c963dde9-0319-47f5-bf0c-b07d3c80ffa6"
    AlgebraicMultigrid = "2169fc97-5a83-5252-b627-83903c6c433c"
    ArnoldiMethod = "ec485272-7323-5ecc-a04f-4719b315124d"
    Arpack = "7d9fca2a-8960-54d3-9f78-7d1dccf2cb97"
    BandedMatrices = "aae01518-5342-5314-be14-df237901396f"
    BlockDiagonals = "0a1fb500-61f7-11e9-3c65-f5ef3456f9f0"
    CKTSO = "8e543fc2-2ef1-4e2d-a99e-39beaa046845"
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    CUDSS = "45b445bb-4962-46a0-9369-b4df9d0f772e"
    CUSOLVERRF = "a8cc9031-bad2-4722-94f5-40deabb4245c"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    CliqueTrees = "60701a23-6482-424a-84db-faee86b9b1f8"
    ConjugateGradients = "f59de78d-195d-4e7b-a078-2e47da4c3ad6"
    Elemental = "902c3f28-d1ec-5e7e-8399-a24c3845ee38"
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    FastAlmostBandedMatrices = "9d29842c-ecb8-4973-b1e9-a27b1157504e"
    FastLapackInterface = "29a986be-02c6-4525-aec4-84b980013641"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    Ginkgo = "4c8bd3c9-ead9-4b5e-a625-08f1338ba0ec"
    HSL = "34c5aeac-e683-54a6-a0e9-6e0fdc586c50"
    HYPRE = "b5ffcf37-a2bd-41ab-a3da-4bd9bc8ad771"
    IterativeSolvers = "42fd0dbc-a981-5370-80f2-aaf504508153"
    JLArrays = "27aeb0d3-9eb9-45fb-866b-73c2ecf80fcb"
    JacobiDavidson = "11c68b98-9c9b-11e8-267b-bbb95576cead"
    KernelAbstractions = "63c18a36-062a-441e-b654-da1e3ab1ce7c"
    KrylovKit = "0b1a1467-8014-51b9-945f-bf0ae24f4b77"
    LAPACK_jll = "51474c39-65e3-53ba-86ba-03b1b862ec14"
    MUMPS = "55d2b088-9f4e-11e9-26c0-150b02ea6a46"
    Metal = "dde4c033-4e86-420c-a63e-0dd931031962"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    PETSc = "ace2c81b-2b5f-4b1e-a30d-d662738edfe0"
    ParU_jll = "9e0b026c-e8ce-559c-a2c4-6a3d5c955bc9"
    Pardiso = "46dd5b70-b6fb-5a00-ae2d-e8fea33afaf2"
    PartitionedArrays = "5a9dfac6-5c52-46f7-8278-5e2210713be9"
    PartitionedSolvers = "11b65f7f-80ac-401b-9ef2-3db765482d62"
    PureUMFPACK = "b7e1f0a2-3c4d-4e5f-9a0b-1c2d3e4f5a6b"
    Reactant = "3c362404-f566-11ee-1572-e11a4b42c853"
    RecursiveFactorization = "f2c3362d-daeb-58d1-803e-2bc74f2840b4"
    SLATE_jll = "cb01ff19-587c-516c-bcf9-532d49da298d"
    STRUMPACK_jll = "86fbd0b9-476f-557c-b766-62c724b42d8c"
    SparseMatricesCSR = "a0a7dd2c-ebf4-11e9-1f05-cf50bc540ca1"
    Sparspak = "e56a9233-b9d6-4f03-8d0f-1825330902ac"
    SpecializingFactorizations = "fa08b7a1-13d3-4faf-875d-5cbc1520e3f3"
    SuperLUDIST = "4cd002a6-0da4-410d-a012-232df062f478"
    TriangularSolve = "d5829a12-d9aa-46ab-831f-fb7c9ab06edf"
    blis_jll = "6136c539-28a5-5bf0-87cc-b183200dce32"
    cuSOLVER = "887afef0-6a32-4de5-add4-7827692ba8fc"

[[deps.LogExpFunctions]]
deps = ["DocStringExtensions", "IrrationalConstants", "LinearAlgebra"]
git-tree-sha1 = "28d620bcdb37a3fb02de9f521928ee453690f414"
registries = "General"
uuid = "2ab3a3ac-af41-5b50-aa03-7779005ae688"
version = "1.0.3"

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

[[deps.LoggingExtras]]
deps = ["Dates", "Logging"]
git-tree-sha1 = "f00544d95982ea270145636c181ceda21c4e2575"
registries = "General"
uuid = "e6f89c97-d47a-5376-807f-9c37f3926c36"
version = "1.2.0"

[[deps.MIMEs]]
git-tree-sha1 = "c64d943587f7187e751162b3b84445bbbd79f691"
registries = "General"
uuid = "6c6e2e6c-3030-632d-7369-2d6c69616d65"
version = "1.1.0"

[[deps.MKL_jll]]
deps = ["Artifacts", "IntelOpenMP_jll", "JLLWrappers", "LazyArtifacts", "Libdl", "oneTBB_jll"]
git-tree-sha1 = "282cadc186e7b2ae0eeadbd7a4dffed4196ae2aa"
registries = "General"
uuid = "856f044c-d86e-5d09-b602-aeab76dc8ba7"
version = "2025.2.0+0"

[[deps.MacroTools]]
git-tree-sha1 = "1e0228a030642014fe5cfe68c2c0a818f9e3f522"
registries = "General"
uuid = "1914dd2f-81c6-5fcd-8719-6d5c9610ff09"
version = "0.5.16"

[[deps.Markdown]]
deps = ["Base64", "JuliaSyntaxHighlighting", "StyledStrings"]
uuid = "d6f4376e-aef5-505a-96c1-9c027394607a"
version = "1.11.0"

[[deps.MaybeInplace]]
deps = ["ArrayInterface", "LinearAlgebra", "MacroTools", "PrecompileTools"]
git-tree-sha1 = "f2cde0ae772162f20287b803e623966d0d94dea9"
registries = "General"
uuid = "bb5d69b7-63fc-4a16-80bd-7e42200c7bdb"
version = "0.1.8"
weakdeps = ["SparseArrays"]

    [deps.MaybeInplace.extensions]
    MaybeInplaceSparseArraysExt = "SparseArrays"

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
version = "2026.10.20"

[[deps.MuladdMacro]]
deps = ["PrecompileTools"]
git-tree-sha1 = "283bf85d4a767481dd924dff0eee1735e95f449e"
registries = "General"
uuid = "46d2c3a1-f734-5fdb-9937-b9b9aeba4221"
version = "0.2.7"

[[deps.NaNMath]]
deps = ["OpenLibm_jll"]
git-tree-sha1 = "dbd2e8cd2c1c27f0b584f6661b4309609c5a685e"
registries = "General"
uuid = "77ba4419-2d1f-58cd-9bb1-8ffee604a2e3"
version = "1.1.4"

[[deps.NetworkOptions]]
uuid = "ca575930-c2e3-43a9-ace4-1e988b2c1908"
version = "1.3.0"

[[deps.NonlinearSolve]]
deps = ["ADTypes", "ArrayInterface", "BracketingNonlinearSolve", "CommonSolve", "ConcreteStructs", "DifferentiationInterface", "FastClosures", "FiniteDiff", "ForwardDiff", "LineSearch", "LinearAlgebra", "LinearSolve", "NonlinearSolveBase", "NonlinearSolveFirstOrder", "NonlinearSolveQuasiNewton", "NonlinearSolveSpectralMethods", "PrecompileTools", "Preferences", "Reexport", "SciMLBase", "Setfield", "SimpleNonlinearSolve", "StaticArraysCore", "SymbolicIndexingInterface"]
git-tree-sha1 = "90afae5b2b33dcd1098e4c1a7b6066f18741bf6f"
registries = "General"
uuid = "8913a72c-1f9b-4ce2-8d82-65094dcecaec"
version = "4.32.0"

    [deps.NonlinearSolve.extensions]
    NonlinearSolveFastLevenbergMarquardtExt = "FastLevenbergMarquardt"
    NonlinearSolveFixedPointAccelerationExt = "FixedPointAcceleration"
    NonlinearSolveLeastSquaresOptimExt = "LeastSquaresOptim"
    NonlinearSolveMINPACKExt = "MINPACK"
    NonlinearSolveNLSolversExt = "NLSolvers"
    NonlinearSolveNLsolveExt = ["NLsolve", "LineSearches"]
    NonlinearSolvePETScExt = ["PETSc", "MPI", "SparseArrays"]
    NonlinearSolveSIAMFANLEquationsExt = "SIAMFANLEquations"
    NonlinearSolveSpeedMappingExt = "SpeedMapping"
    NonlinearSolveSundialsExt = "Sundials"

    [deps.NonlinearSolve.weakdeps]
    FastLevenbergMarquardt = "7a0df574-e128-4d35-8cbd-3d84502bf7ce"
    FixedPointAcceleration = "817d07cb-a79a-5c30-9a31-890123675176"
    LeastSquaresOptim = "0fc2ff8b-aaa3-5acd-a817-1944a5e08891"
    LineSearches = "d3d80556-e9d4-5f37-9878-2ab0fcc64255"
    MINPACK = "4854310b-de5a-5eb6-a2a5-c1dee2bd17f9"
    MPI = "da04e1cc-30fd-572f-bb4f-1f8673147195"
    NLSolvers = "337daf1e-9722-11e9-073e-8b9effe078ba"
    NLsolve = "2774e3e8-f4cf-5e23-947b-6d7e65073b56"
    PETSc = "ace2c81b-2b5f-4b1e-a30d-d662738edfe0"
    SIAMFANLEquations = "084e46ad-d928-497d-ad5e-07fa361a48c4"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    SpeedMapping = "f1835b91-879b-4a3f-a438-e4baacf14412"
    Sundials = "c3572dad-4567-51f8-b174-8c6c989267f4"

[[deps.NonlinearSolveBase]]
deps = ["ADTypes", "Adapt", "ArrayInterface", "CommonSolve", "Compat", "ConcreteStructs", "DifferentiationInterface", "EnumX", "EnzymeCore", "FastClosures", "FunctionWrappers", "FunctionWrappersWrappers", "LinearAlgebra", "LogExpFunctions", "Markdown", "MaybeInplace", "PreallocationTools", "PrecompileTools", "Preferences", "Printf", "RecursiveArrayTools", "RespecializeParams", "SciMLBase", "SciMLJacobianOperators", "SciMLLogging", "SciMLOperators", "SciMLStructures", "Setfield", "StaticArraysCore", "SymbolicIndexingInterface", "TimerOutputs"]
git-tree-sha1 = "00768f7037ef9d876ce94dbdc253f82720cf3f5d"
registries = "General"
uuid = "be0214bd-f91f-a760-ac4e-3421ce2b2da0"
version = "2.55.0"

    [deps.NonlinearSolveBase.extensions]
    NonlinearSolveBaseBandedMatricesExt = "BandedMatrices"
    NonlinearSolveBaseChainRulesCoreExt = "ChainRulesCore"
    NonlinearSolveBaseEnzymeExt = ["ChainRulesCore", "Enzyme"]
    NonlinearSolveBaseForwardDiffExt = "ForwardDiff"
    NonlinearSolveBaseLineSearchExt = "LineSearch"
    NonlinearSolveBaseLinearSolveExt = "LinearSolve"
    NonlinearSolveBaseMooncakeExt = ["ChainRulesCore", "Mooncake"]
    NonlinearSolveBaseReverseDiffExt = "ReverseDiff"
    NonlinearSolveBaseSparseArraysExt = "SparseArrays"
    NonlinearSolveBaseSparseMatrixColoringsExt = "SparseMatrixColorings"
    NonlinearSolveBaseTrackerExt = "Tracker"

    [deps.NonlinearSolveBase.weakdeps]
    BandedMatrices = "aae01518-5342-5314-be14-df237901396f"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    LineSearch = "87fe0de2-c867-4266-b59a-2f0a94fc965b"
    LinearSolve = "7ed4a6bd-45f5-4d41-b270-4a48e9bafcae"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    SparseMatrixColorings = "0a514795-09f3-496d-8182-132a7b665d35"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"

[[deps.NonlinearSolveFirstOrder]]
deps = ["ADTypes", "ArrayInterface", "CommonSolve", "ConcreteStructs", "FiniteDiff", "ForwardDiff", "LineSearch", "LinearAlgebra", "LinearSolve", "MaybeInplace", "NonlinearSolveBase", "PrecompileTools", "Reexport", "SciMLBase", "SciMLJacobianOperators", "SciMLLogging", "SciMLOperators", "Setfield", "Sobol", "StaticArraysCore"]
git-tree-sha1 = "95a105b647b656dfbd7985ede8eb0eaf4b836505"
registries = "General"
uuid = "5959db7a-ea39-4486-b5fe-2dd0bf03d60d"
version = "2.10.0"

[[deps.NonlinearSolveQuasiNewton]]
deps = ["ArrayInterface", "CommonSolve", "ConcreteStructs", "LinearAlgebra", "LinearSolve", "MaybeInplace", "NonlinearSolveBase", "PrecompileTools", "Reexport", "SciMLBase", "SciMLLogging", "SciMLOperators", "StaticArraysCore"]
git-tree-sha1 = "db0bca65e9c849333023a0d5827813947d003f09"
registries = "General"
uuid = "9a2c21bd-3a47-402d-9113-8faf9a0ee114"
version = "1.15.3"
weakdeps = ["ForwardDiff"]

    [deps.NonlinearSolveQuasiNewton.extensions]
    NonlinearSolveQuasiNewtonForwardDiffExt = "ForwardDiff"

[[deps.NonlinearSolveSpectralMethods]]
deps = ["CommonSolve", "ConcreteStructs", "LineSearch", "MaybeInplace", "NonlinearSolveBase", "PrecompileTools", "Reexport", "SciMLBase", "SciMLLogging"]
git-tree-sha1 = "c3e5a641a867b7f37155a78086cf3f22134c088f"
registries = "General"
uuid = "26075421-4e9a-44e1-8bd1-420ed7ad02b2"
version = "1.8.3"
weakdeps = ["ForwardDiff"]

    [deps.NonlinearSolveSpectralMethods.extensions]
    NonlinearSolveSpectralMethodsForwardDiffExt = "ForwardDiff"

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
version = "3.5.8+0"

[[deps.OpenSpecFun_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1346c9208249809840c91b26703912dff463d335"
registries = "General"
uuid = "efe28fd5-8261-553b-a9e1-b2916fc3738e"
version = "0.5.6+0"

[[deps.Opus_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e2bb57a313a74b8104064b7efd01406c0a50d2ff"
registries = "General"
uuid = "91d4177d-7536-5919-b921-800302f37372"
version = "1.6.1+0"

[[deps.OrderedCollections]]
git-tree-sha1 = "b079a6affebde167dad8ffe0d670b53917fbcb68"
registries = "General"
uuid = "bac558e1-5e72-5ebc-8fee-abe8a469f55d"
version = "2.0.3"

[[deps.OrdinaryDiffEq]]
deps = ["ADTypes", "CommonSolve", "DiffEqBase", "DocStringExtensions", "OrdinaryDiffEqBDF", "OrdinaryDiffEqCore", "OrdinaryDiffEqDefault", "OrdinaryDiffEqRosenbrock", "OrdinaryDiffEqTsit5", "OrdinaryDiffEqVerner", "SciMLBase", "SciMLLogging"]
git-tree-sha1 = "bae9b8e5f1d00e51c554648e5094e215164a19f8"
registries = "General"
uuid = "1dea7af3-3e70-54e6-95c3-0bf5283fa5ed"
version = "7.8.1"

[[deps.OrdinaryDiffEqBDF]]
deps = ["ADTypes", "ArrayInterface", "DiffEqBase", "FastBroadcast", "LinearAlgebra", "MacroTools", "MuladdMacro", "OrdinaryDiffEqCore", "OrdinaryDiffEqDifferentiation", "OrdinaryDiffEqNonlinearSolve", "OrdinaryDiffEqSDIRK", "PrecompileTools", "Preferences", "RecursiveArrayTools", "Reexport", "SciMLBase", "TruncatedStacktraces"]
git-tree-sha1 = "e635ef7270b099f0290dfe1a7b75e3b78ce1ef1a"
registries = "General"
uuid = "6ad6398a-0878-4a85-9266-38940aa047c8"
version = "2.4.13"

[[deps.OrdinaryDiffEqCore]]
deps = ["ADTypes", "Accessors", "Adapt", "ArrayInterface", "BinaryHeaps", "CommonSolve", "ConstructionBase", "DiffEqBase", "DocStringExtensions", "EnumX", "EnzymeCore", "FastBroadcast", "FastClosures", "FastPower", "FindFirstFunctions", "FunctionWrappers", "FunctionWrappersWrappers", "InteractiveUtils", "LinearAlgebra", "Logging", "MacroTools", "MuladdMacro", "PrecompileTools", "Preferences", "Printf", "Random", "RecursiveArrayTools", "Reexport", "SciMLBase", "SciMLLogging", "SciMLOperators", "SciMLStructures", "SymbolicIndexingInterface", "TruncatedStacktraces"]
git-tree-sha1 = "5a995982a30ce31999c5504569234ecb91a6e0ef"
registries = "General"
uuid = "bbf590c4-e513-4bbe-9b18-05decba2e5d8"
version = "4.19.0"

    [deps.OrdinaryDiffEqCore.extensions]
    OrdinaryDiffEqCoreMooncakeExt = "Mooncake"
    OrdinaryDiffEqCorePolyesterExt = "Polyester"
    OrdinaryDiffEqCoreSparseArraysExt = "SparseArrays"

    [deps.OrdinaryDiffEqCore.weakdeps]
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    Polyester = "f517fe37-dbe3-4b94-8317-1923a5111588"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"

[[deps.OrdinaryDiffEqDefault]]
deps = ["ADTypes", "DiffEqBase", "EnumX", "LinearAlgebra", "LinearSolve", "OrdinaryDiffEqBDF", "OrdinaryDiffEqCore", "OrdinaryDiffEqRosenbrock", "OrdinaryDiffEqTsit5", "OrdinaryDiffEqVerner", "PrecompileTools", "Preferences", "Reexport", "SciMLBase"]
git-tree-sha1 = "1ce6ba1f52c94059089f835f173fddda90233959"
registries = "General"
uuid = "50262376-6c5a-4cf5-baba-aaf4f84d72d7"
version = "2.6.2"

[[deps.OrdinaryDiffEqDifferentiation]]
deps = ["ADTypes", "ArrayInterface", "ConcreteStructs", "ConstructionBase", "DiffEqBase", "DifferentiationInterface", "FastBroadcast", "FiniteDiff", "ForwardDiff", "FunctionWrappersWrappers", "LinearAlgebra", "LinearSolve", "OrdinaryDiffEqCore", "SciMLBase", "SciMLOperators", "SparseMatrixColorings", "StaticArraysCore"]
git-tree-sha1 = "57ebe5c7130f1def087d4ebc01a4959bba8c7689"
registries = "General"
uuid = "4302a76b-040a-498a-8c04-15b101fed76b"
version = "3.12.4"
weakdeps = ["SparseArrays"]

    [deps.OrdinaryDiffEqDifferentiation.extensions]
    OrdinaryDiffEqDifferentiationSparseArraysExt = "SparseArrays"

[[deps.OrdinaryDiffEqNonlinearSolve]]
deps = ["ADTypes", "ArrayInterface", "CommonSolve", "ConstructionBase", "DiffEqBase", "FastBroadcast", "FastClosures", "ForwardDiff", "LinearAlgebra", "LinearSolve", "MuladdMacro", "NonlinearSolve", "NonlinearSolveBase", "OrdinaryDiffEqCore", "OrdinaryDiffEqDifferentiation", "PreallocationTools", "RecursiveArrayTools", "SciMLBase", "SciMLOperators", "SciMLPublic", "SimpleNonlinearSolve", "SparseArrays", "StaticArraysCore"]
git-tree-sha1 = "3bc20fcc25eae4d01b2884a1e596af2a14ce7829"
registries = "General"
uuid = "127b3ac7-2247-4354-8eb6-78cf4e7c58e8"
version = "2.9.9"

[[deps.OrdinaryDiffEqRosenbrock]]
deps = ["ADTypes", "ArrayInterface", "DiffEqBase", "DifferentiationInterface", "FastBroadcast", "FiniteDiff", "ForwardDiff", "LinearAlgebra", "LinearSolve", "MacroTools", "MuladdMacro", "OrdinaryDiffEqCore", "OrdinaryDiffEqDifferentiation", "OrdinaryDiffEqRosenbrockTableaus", "PrecompileTools", "Preferences", "RecursiveArrayTools", "Reexport", "SciMLBase"]
git-tree-sha1 = "4d6354525db068b9d1578389274b7e6cabc663b4"
registries = "General"
uuid = "43230ef6-c299-4910-a778-202eb28ce4ce"
version = "2.7.5"

[[deps.OrdinaryDiffEqRosenbrockTableaus]]
git-tree-sha1 = "bab0d4ccee6fcb89a786b89207774314523e2e5d"
registries = "General"
uuid = "b4bd8bb3-f80f-41d2-9b21-73a655b304b9"
version = "2.4.2"

[[deps.OrdinaryDiffEqSDIRK]]
deps = ["ADTypes", "CommonSolve", "ConstructionBase", "DiffEqBase", "FastBroadcast", "LinearAlgebra", "MacroTools", "MuladdMacro", "OrdinaryDiffEqCore", "OrdinaryDiffEqDifferentiation", "OrdinaryDiffEqNonlinearSolve", "PrecompileTools", "Preferences", "RecursiveArrayTools", "Reexport", "SciMLBase", "TruncatedStacktraces"]
git-tree-sha1 = "9e2bd5473cf2fb7c813f7c3f93a1f5a61b5a699a"
registries = "General"
uuid = "2d112036-d095-4a1e-ab9a-08536f3ecdbf"
version = "2.9.8"

[[deps.OrdinaryDiffEqTsit5]]
deps = ["CommonSolve", "DiffEqBase", "FastBroadcast", "LinearAlgebra", "MuladdMacro", "OrdinaryDiffEqCore", "PrecompileTools", "Preferences", "RecursiveArrayTools", "Reexport", "SciMLBase", "TruncatedStacktraces"]
git-tree-sha1 = "371de3eb5985febd9d7babb0937520653f2b15ca"
registries = "General"
uuid = "b1df2697-797e-41e3-8120-5422d3b24e4a"
version = "2.1.5"

[[deps.OrdinaryDiffEqVerner]]
deps = ["DiffEqBase", "FastBroadcast", "LinearAlgebra", "MuladdMacro", "OrdinaryDiffEqCore", "PrecompileTools", "Preferences", "RecursiveArrayTools", "Reexport", "SciMLBase", "TruncatedStacktraces"]
git-tree-sha1 = "5a66a18325e678f260e849a62840cb4903ece511"
registries = "General"
uuid = "79d7bb75-1356-48c1-b8c0-6832512096c2"
version = "2.4.2"

[[deps.PCRE2_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "efcefdf7-47ab-520b-bdef-62a2eaa19f15"
version = "10.47.0+0"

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
git-tree-sha1 = "ddcc36fd83fb4cd459a53c891981697bde0d3de6"
registries = "General"
uuid = "995b91a9-d308-5afd-9ec6-746e21dbc043"
version = "1.5.1"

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

[[deps.PreallocationTools]]
deps = ["Adapt", "ArrayInterface", "PrecompileTools", "SciMLPublic"]
git-tree-sha1 = "cd00e28071a75c98664663f87c2ae447d25c0503"
registries = "General"
uuid = "d236fae5-4411-538c-8e31-a6e3d9e00b46"
version = "1.7.1"

    [deps.PreallocationTools.extensions]
    PreallocationToolsEnzymeCoreExt = "EnzymeCore"
    PreallocationToolsForwardDiffExt = "ForwardDiff"
    PreallocationToolsReverseDiffExt = "ReverseDiff"

    [deps.PreallocationTools.weakdeps]
    EnzymeCore = "f151be2c-9106-41f4-ab19-57ee4f262869"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"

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

[[deps.PrettyTables]]
deps = ["Crayons", "LaTeXStrings", "Markdown", "PrecompileTools", "Printf", "REPL", "Reexport", "StringManipulation", "StyledStrings", "Tables"]
git-tree-sha1 = "99fd8f32ab6728ff205cddd24e2d9ea6cbb498d3"
registries = "General"
uuid = "08abe8d2-0d0c-5749-adfa-8a2ac140af0d"
version = "3.5.0"

    [deps.PrettyTables.extensions]
    PrettyTablesExcelExt = "XLSX"
    PrettyTablesTypstryExt = "Typstry"
    PrettyTablesWriteDocxExt = "WriteDocx"

    [deps.PrettyTables.weakdeps]
    Typstry = "f0ed7684-a786-439e-b1e3-3b82803b501e"
    WriteDocx = "d049ceea-54ee-41d7-a26f-ba29db3b6599"
    XLSX = "fdbf4ff8-1666-58a4-91e7-1b58723a45e0"

[[deps.Printf]]
deps = ["Unicode"]
uuid = "de0858da-6303-5e67-8744-51eddeeeb8d7"
version = "1.11.0"

[[deps.PtrArrays]]
git-tree-sha1 = "4fbbafbc6251b883f4d2705356f3641f3652a7fe"
registries = "General"
uuid = "43287f4e-b6f4-7ad1-bb20-aadabca52c3d"
version = "1.4.0"

[[deps.PureKLU]]
deps = ["LinearAlgebra", "PrecompileTools", "SparseArrays"]
git-tree-sha1 = "ad0e84647fe7b3c2ae02aaeace1522139aaf6a27"
registries = "General"
uuid = "0c0d3e7f-3a8b-4f7e-b6f1-9a4d2e7c1f01"
version = "1.6.0"
weakdeps = ["ForwardDiff"]

    [deps.PureKLU.extensions]
    PureKLUForwardDiffExt = "ForwardDiff"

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
git-tree-sha1 = "0c0dcffc464cda2ff33fc8ffc1dd1bdd53cd98be"
registries = "General"
uuid = "3cdcf5f2-1ef4-517c-9805-6587b60abb01"
version = "1.4.0"

[[deps.RecipesPipeline]]
deps = ["Dates", "NaNMath", "PlotUtils", "PrecompileTools", "RecipesBase"]
git-tree-sha1 = "45cf9fd0ca5839d06ef333c8201714e888486342"
registries = "General"
uuid = "01d81517-befc-4cb6-b9ec-a95719d0359c"
version = "0.6.12"

[[deps.RecursiveArrayTools]]
deps = ["Adapt", "ArrayInterface", "GPUArraysCore", "LinearAlgebra", "PrecompileTools", "RecipesBase", "SciMLPublic", "SciMLStructures", "StaticArraysCore", "SymbolicIndexingInterface"]
git-tree-sha1 = "e6391348505df3c9c33008c0fec050862b834bf4"
registries = "General"
uuid = "731186ca-8d62-57ce-b412-fbd966d074cd"
version = "4.5.5"

    [deps.RecursiveArrayTools.extensions]
    RecursiveArrayToolsCUDAExt = "CUDA"
    RecursiveArrayToolsFastBroadcastExt = "FastBroadcast"
    RecursiveArrayToolsFastBroadcastPolyesterExt = ["FastBroadcast", "Polyester"]
    RecursiveArrayToolsForwardDiffExt = "ForwardDiff"
    RecursiveArrayToolsKernelAbstractionsExt = "KernelAbstractions"
    RecursiveArrayToolsMeasurementsExt = "Measurements"
    RecursiveArrayToolsMonteCarloMeasurementsExt = "MonteCarloMeasurements"
    RecursiveArrayToolsMooncakeExt = "Mooncake"
    RecursiveArrayToolsReverseDiffExt = ["ReverseDiff", "Zygote"]
    RecursiveArrayToolsSparseArraysExt = ["SparseArrays"]
    RecursiveArrayToolsStatisticsExt = "Statistics"
    RecursiveArrayToolsStructArraysExt = "StructArrays"
    RecursiveArrayToolsTablesExt = ["Tables"]
    RecursiveArrayToolsTrackerExt = "Tracker"
    RecursiveArrayToolsZygoteExt = "Zygote"

    [deps.RecursiveArrayTools.weakdeps]
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    FastBroadcast = "7034ab61-46d4-4ed7-9d0f-46aef9175898"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    KernelAbstractions = "63c18a36-062a-441e-b654-da1e3ab1ce7c"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    MonteCarloMeasurements = "0987c9cc-fe09-11e8-30f0-b96dd679fdca"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    Polyester = "f517fe37-dbe3-4b94-8317-1923a5111588"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"
    StructArrays = "09ab397b-f2b6-538f-b94a-2f83cf4a842a"
    Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"
    Zygote = "e88e6eb3-aa80-5325-afca-941959d7151f"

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

[[deps.RespecializeParams]]
deps = ["FunctionWrappersWrappers", "PrecompileTools"]
git-tree-sha1 = "140c074bb63518a0e1ec2c8aba2a8a5719bcf21c"
registries = "General"
uuid = "9fe22ead-9e00-4db2-8b46-706a60d40f5e"
version = "1.3.0"

[[deps.RuntimeGeneratedFunctions]]
deps = ["ExprTools", "PrecompileTools", "SHA", "Serialization"]
git-tree-sha1 = "9bb075002b40849582905394bb3031fb77aa102d"
registries = "General"
uuid = "7e49a35a-f44a-4d26-94aa-eba1b4ca6b47"
version = "0.5.27"

[[deps.SHA]]
uuid = "ea8e919c-243c-51af-8825-aaa63cd721ce"
version = "1.0.0"

[[deps.SciMLBase]]
deps = ["ADTypes", "Accessors", "Adapt", "ArrayInterface", "CommonSolve", "ConstructionBase", "Distributed", "DocStringExtensions", "EnumX", "FindFirstFunctions", "FunctionWrappersWrappers", "IteratorInterfaceExtensions", "LinearAlgebra", "Logging", "LoggingExtras", "Markdown", "PreallocationTools", "PrecompileTools", "Preferences", "Printf", "Random", "RecipesBase", "RecursiveArrayTools", "RuntimeGeneratedFunctions", "SciMLOperators", "SciMLPublic", "SciMLStructures", "StaticArraysCore", "Statistics", "SymbolicIndexingInterface"]
git-tree-sha1 = "85f85c3c5b949e7d691047e758e3fdb77c21310c"
registries = "General"
uuid = "0bca4576-84f4-4d90-8ffe-ffa030f20462"
version = "3.58.0"

    [deps.SciMLBase.extensions]
    SciMLBaseChainRulesCoreExt = "ChainRulesCore"
    SciMLBaseDifferentiationInterfaceExt = "DifferentiationInterface"
    SciMLBaseDistributionsExt = "Distributions"
    SciMLBaseEnzymeExt = "Enzyme"
    SciMLBaseForwardDiffExt = "ForwardDiff"
    SciMLBaseFunctionPropertiesExt = "FunctionProperties"
    SciMLBaseMakieExt = ["Makie", "GeometryBasics"]
    SciMLBaseMeasurementsExt = "Measurements"
    SciMLBaseMonteCarloMeasurementsExt = "MonteCarloMeasurements"
    SciMLBaseMooncakeExt = "Mooncake"
    SciMLBasePartialFunctionsExt = "PartialFunctions"
    SciMLBasePyCallExt = "PyCall"
    SciMLBasePythonCallExt = "PythonCall"
    SciMLBaseRCallExt = "RCall"
    SciMLBaseReactantCoreExt = "ReactantCore"
    SciMLBaseReactantExt = "Reactant"
    SciMLBaseReverseDiffExt = ["ReverseDiff", "ForwardDiff"]
    SciMLBaseStaticArraysExt = "StaticArrays"
    SciMLBaseTrackerExt = "Tracker"
    SciMLBaseZygoteExt = ["Zygote", "ChainRulesCore", "ZygoteRules", "FillArrays"]

    [deps.SciMLBase.weakdeps]
    ChainRules = "082447d4-558c-5d27-93f4-14fc19e9eca2"
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    DifferentiationInterface = "a0c0ee7d-e4b9-4e03-894e-1c5f64a51d63"
    Distributions = "31c24e10-a181-5473-b8eb-7969acd0382f"
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"
    FillArrays = "1a297f60-69ca-5386-bcde-b61e274b549b"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    FunctionProperties = "f62d2435-5019-4c03-9749-2d4c77af0cbc"
    GeometryBasics = "5c1252a2-5f33-56bf-86c9-59e7332b4326"
    Makie = "ee78f7c6-11fb-53f2-987a-cfe4a2b5a57a"
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    MonteCarloMeasurements = "0987c9cc-fe09-11e8-30f0-b96dd679fdca"
    Mooncake = "da2b9cff-9c12-43a0-ae48-6db2b0edb7d6"
    PartialFunctions = "570af359-4316-4cb7-8c74-252c00c2016b"
    PyCall = "438e738f-606a-5dbb-bf0a-cddfbfd45ab0"
    PythonCall = "6099a3de-0909-46bc-b1f4-468b9a2dfc0d"
    RCall = "6f49c342-dc21-5d91-9882-a32aef131414"
    Reactant = "3c362404-f566-11ee-1572-e11a4b42c853"
    ReactantCore = "a3311ec8-5e00-46d5-b541-4f83e724a433"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"
    Zygote = "e88e6eb3-aa80-5325-afca-941959d7151f"
    ZygoteRules = "700de1a5-db45-46bc-99cf-38207098b444"

[[deps.SciMLJacobianOperators]]
deps = ["ADTypes", "ArrayInterface", "ConcreteStructs", "ConstructionBase", "DifferentiationInterface", "FastClosures", "LinearAlgebra", "SciMLBase", "SciMLOperators"]
git-tree-sha1 = "781d5413c2991e581da86979b0d9f86f9a034a1c"
registries = "General"
uuid = "19f34311-ddf3-4b8b-af20-060888a46c0e"
version = "0.1.20"

[[deps.SciMLLogging]]
deps = ["Logging", "LoggingExtras", "PrecompileTools", "Preferences"]
git-tree-sha1 = "3aafee7edc2ec7e71f50dcc6816cb031fac390a0"
registries = "General"
uuid = "a6db7da4-7206-11f0-1eab-35f2a5dbe1d1"
version = "2.1.0"

    [deps.SciMLLogging.extensions]
    SciMLLoggingTracyExt = "Tracy"

    [deps.SciMLLogging.weakdeps]
    Tracy = "e689c965-62c8-4b79-b2c5-8359227902fd"

[[deps.SciMLOperators]]
deps = ["Accessors", "Adapt", "ArrayInterface", "DocStringExtensions", "LinearAlgebra", "PrecompileTools", "SciMLPublic"]
git-tree-sha1 = "2712b6eeef282b5cd8c38660e68c001a4b9b24e2"
registries = "General"
uuid = "c0aeaf25-5076-4817-a8d5-81caf7dfa961"
version = "1.30.3"

    [deps.SciMLOperators.extensions]
    SciMLOperatorsLoopVectorizationExt = "LoopVectorization"
    SciMLOperatorsSparseArraysExt = "SparseArrays"

    [deps.SciMLOperators.weakdeps]
    LoopVectorization = "bdcacae8-1622-11e9-2a5c-532679323890"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"

[[deps.SciMLPublic]]
deps = ["PrecompileTools"]
git-tree-sha1 = "74685afb51732a464fbce79a72708f7c4203ceb7"
registries = "General"
uuid = "431bcebd-1456-4ced-9d72-93c2757fff0b"
version = "1.3.0"

[[deps.SciMLStructures]]
deps = ["ArrayInterface", "PrecompileTools"]
git-tree-sha1 = "4b8fc0ffe22b4ecba7a02f1fec0b3757db014d0c"
registries = "General"
uuid = "53ae85a6-f571-4167-b2af-e1d143709226"
version = "1.10.6"

[[deps.Scratch]]
deps = ["Dates"]
git-tree-sha1 = "9b81b8393e50b7d4e6d0a9f14e192294d3b7c109"
registries = "General"
uuid = "6c6a2e73-6563-6170-7368-637461726353"
version = "1.3.0"

[[deps.Serialization]]
uuid = "9e88b42a-f829-5b0c-bbe9-9e923198166b"
version = "1.11.0"

[[deps.Setfield]]
deps = ["ConstructionBase", "Future", "MacroTools", "StaticArraysCore"]
git-tree-sha1 = "c5391c6ace3bc430ca630251d02ea9687169ca68"
registries = "General"
uuid = "efcf1570-3423-57d1-acb7-fd33fddbac46"
version = "1.1.2"

[[deps.Showoff]]
deps = ["Dates"]
git-tree-sha1 = "8238217340ad0aaabe11afe39c1098b5bc9f4c8e"
registries = "General"
uuid = "992d4aef-0814-514b-bc4d-f2e9a6c4116f"
version = "1.1.1"

[[deps.SimpleNonlinearSolve]]
deps = ["ADTypes", "ArrayInterface", "BracketingNonlinearSolve", "CommonSolve", "ConcreteStructs", "DifferentiationInterface", "FastClosures", "FiniteDiff", "ForwardDiff", "LineSearch", "LinearAlgebra", "MaybeInplace", "NonlinearSolveBase", "PrecompileTools", "Reexport", "SciMLBase", "SciMLLogging", "Setfield", "StaticArraysCore"]
git-tree-sha1 = "8d9ec24ec7bd126abf97b44ba5bdd6d280572095"
registries = "General"
uuid = "727e6d20-b764-4bd8-a329-72de5adea6c7"
version = "2.14.6"

    [deps.SimpleNonlinearSolve.extensions]
    SimpleNonlinearSolveChainRulesCoreExt = "ChainRulesCore"
    SimpleNonlinearSolveReverseDiffExt = "ReverseDiff"
    SimpleNonlinearSolveTrackerExt = "Tracker"

    [deps.SimpleNonlinearSolve.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    ReverseDiff = "37e2e3b7-166d-5795-8a7a-e32c996b4267"
    Tracker = "9f7883ad-71c0-57eb-9f7f-b5c9e6d3789c"

[[deps.Sobol]]
deps = ["DelimitedFiles", "Random"]
git-tree-sha1 = "5a74ac22a9daef23705f010f72c81d6925b19df8"
registries = "General"
uuid = "ed01d8cd-4d21-5b2a-85b4-cc3bdc58bad4"
version = "1.5.0"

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

[[deps.SparseColumnPivotedQR]]
deps = ["LinearAlgebra", "PrecompileTools", "SparseArrays"]
git-tree-sha1 = "8cf1a59c78dd6f900feb366e5a574f99ed278ef1"
registries = "General"
uuid = "a57abbd0-fea5-4d57-96be-5e525945e8e4"
version = "2.1.8"
weakdeps = ["AMD"]

    [deps.SparseColumnPivotedQR.extensions]
    SparseColumnPivotedQRAMDExt = "AMD"

[[deps.SparseMatrixColorings]]
deps = ["ADTypes", "DocStringExtensions", "LinearAlgebra", "PrecompileTools", "Random", "SparseArrays"]
git-tree-sha1 = "0730f14b07c68fd3b3a6fae89a829a5124a7ae7e"
registries = "General"
uuid = "0a514795-09f3-496d-8182-132a7b665d35"
version = "0.4.29"

    [deps.SparseMatrixColorings.extensions]
    SparseMatrixColoringsAMDGPUExt = "AMDGPU"
    SparseMatrixColoringsCUDAExt = ["CUDA", "cuSPARSE"]
    SparseMatrixColoringsCliqueTreesExt = "CliqueTrees"
    SparseMatrixColoringsColorsExt = "Colors"
    SparseMatrixColoringsGPUArraysExt = "GPUArrays"
    SparseMatrixColoringsJuMPExt = ["JuMP", "MathOptInterface"]

    [deps.SparseMatrixColorings.weakdeps]
    AMDGPU = "21141c5a-9bdb-4563-92ae-f87d6854732e"
    CUDA = "052768ef-5323-5732-b1bb-66c8b64840ba"
    CliqueTrees = "60701a23-6482-424a-84db-faee86b9b1f8"
    Colors = "5ae59095-9a9b-59fe-a467-6f913c188581"
    GPUArrays = "0c68f7d7-f131-5f86-a1c3-88cf8149b2d7"
    JuMP = "4076af6c-e467-56ae-b986-b466b2749572"
    MathOptInterface = "b8f27783-ece8-5eb3-8dc8-9495eed66fee"
    cuSPARSE = "b26da814-b3bc-49ef-b0ee-c816305aa060"

[[deps.SpecialFunctions]]
deps = ["IrrationalConstants", "LogExpFunctions", "OpenLibm_jll", "OpenSpecFun_jll"]
git-tree-sha1 = "429071b23f4c9a13fb6582f807cc2ef454082408"
registries = "General"
uuid = "276daf66-3868-5448-9aa4-cd146d93841b"
version = "2.9.0"

    [deps.SpecialFunctions.extensions]
    SpecialFunctionsChainRulesCoreExt = "ChainRulesCore"

    [deps.SpecialFunctions.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"

[[deps.StaticArraysCore]]
git-tree-sha1 = "6ab403037779dae8c514bad259f32a447262455a"
registries = "General"
uuid = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
version = "1.4.4"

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

[[deps.StringManipulation]]
deps = ["PrecompileTools", "StyledStrings"]
git-tree-sha1 = "9e3a02d73a8f0a9be04e677dbef758aab40f8bea"
registries = "General"
uuid = "892a3eda-7b42-436c-8928-eab12a02cf0e"
version = "0.6.1"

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

[[deps.SymbolicIndexingInterface]]
deps = ["Accessors", "ArrayInterface", "PrecompileTools", "RuntimeGeneratedFunctions", "StaticArraysCore"]
git-tree-sha1 = "7eb6da9656581ac9fbffaef3ef7950a090a5002a"
registries = "General"
uuid = "2efcf032-c050-4f8e-a9bb-153293bab1f5"
version = "0.3.55"
weakdeps = ["PrettyTables"]

    [deps.SymbolicIndexingInterface.extensions]
    SymbolicIndexingInterfacePrettyTablesExt = "PrettyTables"

[[deps.TOML]]
deps = ["Dates"]
uuid = "fa267f1f-6049-4f14-aa54-33bafae1ed76"
version = "1.0.3"

[[deps.TableTraits]]
deps = ["IteratorInterfaceExtensions"]
git-tree-sha1 = "c06b2f539df1c6efa794486abfb6ed2022561a39"
registries = "General"
uuid = "3783bdb8-4a98-5b6b-af9a-565f29a5fe9c"
version = "1.0.1"

[[deps.Tables]]
deps = ["DataAPI", "DataValueInterfaces", "IteratorInterfaceExtensions", "OrderedCollections", "TableTraits"]
git-tree-sha1 = "a94d9bdda1b7bed0046cea645639ab3f62196fac"
registries = "General"
uuid = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"
version = "1.14.0"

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

[[deps.TimerOutputs]]
deps = ["ExprTools", "PrettyTables", "Printf", "Tables"]
git-tree-sha1 = "2244393f04554e24b54896b430b2ab3850a2232d"
registries = "General"
uuid = "a759f4b9-e2f1-59dc-863e-4aeb61b1ea8f"
version = "1.2.2"

    [deps.TimerOutputs.extensions]
    FlameGraphsExt = "FlameGraphs"

    [deps.TimerOutputs.weakdeps]
    FlameGraphs = "08572546-2f56-4bcf-ba4e-bab62c3a3f89"

[[deps.Tricks]]
git-tree-sha1 = "311349fd1c93a31f783f977a71e8b062a57d4101"
registries = "General"
uuid = "410a4b4d-49e4-4fbc-ab6d-cb71b17b3775"
version = "0.1.13"

[[deps.TruncatedStacktraces]]
deps = ["InteractiveUtils", "MacroTools", "Preferences"]
git-tree-sha1 = "ea3e54c2bdde39062abf5a9758a23735558705e1"
registries = "General"
uuid = "781d530d-4396-4725-bb49-402e4bee1e77"
version = "1.4.0"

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
git-tree-sha1 = "9a5e6e8f1a7c40941465c04840145e527f0d6b4b"
registries = "General"
uuid = "35661453-b289-5fab-8a00-3d9160c6a3a4"
version = "1.5.0+0"

[[deps.Xorg_xkeyboard_config_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xkbcomp_jll"]
git-tree-sha1 = "df77b22eb77051b3d0ef30aab979684f7482c66f"
registries = "General"
uuid = "33bec58e-1273-512f-9401-5d533626f822"
version = "2.48.0+0"

[[deps.Xorg_xtrans_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "a63799ff68005991f9d9491b6e95bd3478d783cb"
registries = "General"
uuid = "c5fb5394-a638-5e4d-96e5-b29de1b5cf10"
version = "1.6.0+0"

[[deps.Zlib_jll]]
deps = ["Libdl"]
uuid = "83775a58-1f1d-513f-b197-d71354ab007a"
version = "1.3.2+0"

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
git-tree-sha1 = "1fcd6cf05d23adab0b5ffc496d020537215751dc"
registries = "General"
uuid = "b53b4c65-9356-5827-b1ea-8c7a1a84506f"
version = "1.6.59+1"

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
version = "1.70.0+0"

[[deps.oneTBB_jll]]
deps = ["Artifacts", "JLLWrappers", "LazyArtifacts", "Libdl"]
git-tree-sha1 = "ed2d8d4ad96c03d3abe3382cdbbdea9489b63636"
registries = "General"
uuid = "1317d2d5-d96f-522e-a858-c73665f53c3e"
version = "2023.1.0+0"

[[deps.p7zip_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "3f19e933-33d8-53b3-aaab-bd5110c3b7a0"
version = "17.8.3+0"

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
# ╟─8133becf-ba10-4326-b8cd-f0f969233d4d
# ╟─8bdc1f80-cb2a-11f1-a097-b1d10cb7a20f
# ╟─5ce51b77-a248-4d74-8b6f-cedd14625629
# ╟─5c658517-ce1e-4781-b6d4-ce132f3d3d80
# ╟─d09b439f-842f-4c70-afd5-03036f00121b
# ╟─78308be0-a8bd-4c65-8f0b-99a036f495c4
# ╟─ac847028-a5c3-41aa-bf20-e1cdd3cc1834
# ╟─1760114f-121b-4d46-9a76-66cc43804521
# ╟─081281ea-a07b-446b-b4ba-be3705685660
# ╟─032c7727-89f9-4a11-b448-555d011ab5f7
# ╟─89cd9de5-7014-480b-807a-c67ec0df827e
# ╟─0c200f65-733a-4ec3-a1c6-d7d4ec7c0414
# ╟─56f68df1-1092-4868-8338-69232230c0e3
# ╟─6a18d1c3-bf9d-401e-9af5-777459408f4e
# ╟─f3d6fb56-8931-47be-913c-7bff0b49ce79
# ╟─a6454582-5c1d-4468-be36-ea8c87b30b36
# ╟─e3185dda-057f-49a5-9ec3-6dbe056f3a12
# ╟─bfcfcc44-13ad-48ab-97be-2c76baf8f346
# ╟─eb7ecf2b-ff46-4b66-ba4c-2c3c50eb98fc
# ╟─c7ba8753-ec1a-4075-be46-e10dd72f0b54
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
