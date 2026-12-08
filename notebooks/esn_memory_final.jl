### A Pluto.jl notebook ###
# v1.1.0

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

# ╔═╡ f3f49249-dc28-4f90-a5ae-c7978306d03b
begin
    using PlutoUI
    using Plots
    using LinearAlgebra
    using Random
    using Statistics
    using Printf
    using SparseArrays   # listed in the package environment; kept so Pluto doesn't modify it
    gr()
    default(size=(850, 400), linewidth=2.4, legendfontsize=9,
        guidefontsize=11, tickfontsize=9, titlefontsize=12,
        gridalpha=0.16, background_color=:white, foreground_color=:black)
    TableOfContents(title="Notebook map", depth=2, aside=true)
end

# ╔═╡ f38b2ffc-80a4-4f5a-91c9-bc701e7ea419
md"""
# Where Does an Echo State Network Keep Its Memory?
### And how much can it hold?

*Take the tanh away, and the echoes become something you can calculate.*
"""

# ╔═╡ e5121482-3929-4d22-a255-accb1a466884
md"""
## I · The question, and why ESNs matter now

Give two identical reservoirs two different input histories. Then feed both of them **zero**. Their inputs now agree exactly, yet their states stay different for a while. Where is that difference stored, how long does it last, and how much of the past can a reservoir hold at once?

The earlier version of this notebook showed *that* echo state networks remember. This one explains *why*, using one tool: drop the ``\tanh``, and the reservoir becomes a linear system we can solve exactly.

### Background in one paragraph

Herbert Jaeger introduced echo state networks in 2001. The recipe: build a recurrent network with random weights, **freeze it**, and train only a linear readout, usually by ridge regression. That sidesteps backpropagation through time entirely.

| Standard RNN | Echo State Network |
|:--|:--|
| Trains input, recurrent, and output weights | Freezes input and recurrent weights |
| Learns its dynamics with backpropagation through time | Gets its dynamics from the fixed random reservoir |
| Output head trained jointly | Linear readout fit by ridge regression |

### Where ESNs show up today

- **Forecasting chaotic and weather-like systems.** [Next generation reservoir computing](https://link.springer.com/10.1038/s41467-021-25801-2) replaces the random reservoir with time-delayed features. It has been applied to an [atmospheric weather model](https://arxiv.org/abs/2203.13294), and researchers are [combining it with classic ESNs](https://arxiv.org/html/2403.18953v2).
- **Physical reservoirs.** Only the readout is trained, so the reservoir can be any physical system with fading memory: [photonic hardware](https://hal.univ-grenoble-alpes.fr/PHOTO/hal-05423988v1), [light-controlled memristor arrays](https://arxiv.org/abs/2602.12938) for edge devices, even [magnetic domains](https://pmc.ncbi.nlm.nih.gov/articles/PMC11721694).
- **Low-energy, neuromorphic computing.** A [2026 review](https://vtechworks.lib.vt.edu/items/4dd04eda-1d23-43fa-93bd-a1e66a8788f4) compares ESNs with spiking reservoirs for energy-limited hardware.
- **Modern sequence models.** A [2025 survey](https://arxiv.org/abs/2504.11757) frames reservoir computing as a state-space model with a *fixed* transition. Models like S4 and Mamba are linear recurrences too, but they learn their transition. The linear analysis below is a stripped-down view of how those models remember.
"""

# ╔═╡ 6bad6be2-8e7a-46e9-9f19-950499dd251d
md"""
### Shared helper functions

One Julia function per operation. The update is

```math
x_t = \tanh\left(W_{\mathrm{in}}u_t + W x_{t-1}\right),
```

and passing `linear=true` drops the ``\tanh`` so that ``x_t = W_{\mathrm{in}}u_t + W x_{t-1}``.
"""

# ╔═╡ d7a7a3cc-8c3d-4f16-9293-de8fc88b2875
begin
    function scale_spectral_radius(W, target_radius)
        radius = maximum(abs.(eigvals(Matrix(W))))
        radius > 1e-12 || error("Cannot scale a zero-spectral-radius matrix")
        Matrix(W) .* (target_radius / radius)
    end

    function make_reservoir(n; spectral_radius=0.9, sparsity=0.85, seed=41)
        rng = MersenneTwister(seed)
        A = randn(rng, n, n) ./ sqrt(n)
        A .*= (rand(rng, n, n) .>= sparsity)
        scale_spectral_radius(A, spectral_radius)
    end

    # Columns of X are states; X[:, t+1] is the state right after reading u[t].
    function run_reservoir(u, Win, W; x0=zeros(size(W, 1)), linear=false)
        n = size(W, 1)
        X = Matrix{Float64}(undef, n, length(u) + 1)
        X[:, 1] = x0
        x = Float64.(copy(x0))
        for t in eachindex(u)
            z = Win .* u[t] .+ W * x
            x = linear ? z : tanh.(z)
            X[:, t+1] = x
        end
        X
    end

    # Ridge readout with an appended bias row.
    function train_readout(X, y; ridge=1e-5)
        Z = vcat(X, ones(1, size(X, 2)))
        targets = ndims(y) == 1 ? reshape(y, 1, :) : y
        G = Z * Z' + ridge * I
        Matrix((G \ (Z * targets'))')
    end

    predict_readout(Wout, X) = Wout * vcat(X, ones(1, size(X, 2)))

    safe_corr2(a, b) = (std(a) < 1e-10 || std(b) < 1e-10) ? 0.0 :
        clamp(cor(a, b)^2, 0.0, 1.0)

    # Held-out squared correlation for reconstructing u[t-k], k in min_delay:max_delay.
    function memory_curve(u, X; max_delay=30, min_delay=1, washout=100,
                          train_fraction=0.65, ridge=1e-4)
        start_t = max(washout + 1, max_delay + 1)
        ts = collect(start_t:length(u))
        states = X[:, ts .+ 1]
        delays = min_delay:max_delay
        targets = reduce(vcat, (reshape(u[ts .- k], 1, :) for k in delays))
        split = floor(Int, train_fraction * length(ts))
        Wout = train_readout(states[:, 1:split], targets[:, 1:split]; ridge=ridge)
        P = predict_readout(Wout, states[:, split+1:end])
        [safe_corr2(vec(P[i, :]), vec(targets[i, split+1:end])) for i in eachindex(delays)]
    end

    # Stamp vectors W^k w for k = 0, ..., K-1, stored as columns.
    function stamp_vectors(W, w, K)
        V = Matrix{eltype(w)}(undef, length(w), K)
        v = copy(w)
        for k in 1:K
            V[:, k] = v
            v = W * v
        end
        V
    end

    # C = Σ_k W^k w wᵀ (W^k)ᵀ  (the state covariance divided by the input variance).
    function state_gram(W, w; tol=1e-14, maxterms=20_000)
        C = w * w'
        v = W * w
        n0 = norm(w)
        for _ in 1:maxterms
            norm(v) < tol * n0 && break
            C += v * v'
            v = W * v
        end
        C
    end

    # Exact linear memory capacity MC_k = (W^k w)ᵀ C⁻¹ (W^k w), k = 0, ..., K-1.
    function theory_memory(W, w, K; kwargs...)
        C = state_gram(W, w; kwargs...)
        V = stamp_vectors(W, w, K)
        F = lu(C; check=false)
        solve = issuccess(F) ? (v -> F \ v) : (v -> pinv(Matrix(C)) * v)
        [dot(V[:, k], solve(V[:, k])) for k in 1:K]
    end

    nothing
end

# ╔═╡ 7dabe929-c4a3-44bf-86cd-75e9bb049a79
md"""
## II · One reservoir you can do by hand

Every idea in this notebook gets checked first on a reservoir small enough to fit on a blackboard: two neurons.

```math
W = \begin{bmatrix} 0.7 & 0.2 \\ -0.15 & 0.65 \end{bmatrix}, \qquad
w = \begin{bmatrix} 1 \\ -0.6 \end{bmatrix}
```

Both sequences below get the same pulse at step 3. Sequence B gets one extra pulse. After that, both receive zeros.
"""

# ╔═╡ 70eb9a0a-9626-4ae6-85e8-18fac0433cbd
begin
    W2 = [0.7 0.2; -0.15 0.65]
    w2 = [1.0, -0.6]
    nothing
end

# ╔═╡ 14aa4e71-9d3c-4dec-80a6-1f933d6c51e3
md"""
**When does Sequence B get its extra pulse?** $(@bind ii_pulse_time Slider(4:12, default=7, show_value=true))

**How strong is that pulse?** $(@bind ii_pulse_strength Slider(0.1:0.1:2.0, default=1.0, show_value=true))

**Which step should we look at?** $(@bind ii_observe Slider(1:24, default=12, show_value=true))
"""

# ╔═╡ 1919e93a-d117-45ad-8988-93101c593af5
begin
    ii_T = 24
    ii_A = zeros(ii_T)
    ii_B = zeros(ii_T)
    ii_A[3] = 1.0
    ii_B[3] = 1.0
    ii_B[ii_pulse_time] += ii_pulse_strength
    ii_XA = run_reservoir(ii_A, w2, W2)
    ii_XB = run_reservoir(ii_B, w2, W2)
    ii_dist = [norm(ii_XA[:, t] - ii_XB[:, t]) for t in 1:(ii_T + 1)]
    nothing
end

# ╔═╡ e4163207-d094-4996-82f0-ee99731c9452
let
    idx = ii_observe + 1
    p1 = plot(1:ii_T, ii_A; label="Sequence A", color=:royalblue, marker=:circle,
        markersize=3, xlabel="Time step", ylabel="Input", title="Two input histories",
        ylims=(-0.15, 3.2))
    plot!(p1, 1:ii_T, ii_B; label="Sequence B", color=:darkorange, linestyle=:dash,
        marker=:diamond, markersize=3)
    vline!(p1, [ii_observe]; color=:black, linestyle=:dot, label="Observed step")

    p2 = plot(ii_XA[1, 1:idx], ii_XA[2, 1:idx]; label="A", color=:royalblue,
        xlabel="Neuron 1", ylabel="Neuron 2", title="Phase plane",
        xlims=(-1.05, 1.05), ylims=(-1.05, 1.05), aspect_ratio=:equal)
    plot!(p2, ii_XB[1, 1:idx], ii_XB[2, 1:idx]; label="B", color=:darkorange)
    scatter!(p2, [ii_XA[1, idx]], [ii_XA[2, idx]]; color=:royalblue, markersize=7, label="")
    scatter!(p2, [ii_XB[1, idx]], [ii_XB[2, idx]]; color=:darkorange, markersize=7, label="")
    plot(p1, p2; layout=(1, 2), size=(950, 380))
end

# ╔═╡ 5071950e-adec-4f11-bd83-6e77af67d461
begin
    ii_lambda = eigvals(W2)
    ii_mod = abs(ii_lambda[1])
    ii_angle = abs(angle(ii_lambda[1]))
    md"""
### The hand calculation

For a 2×2 matrix the eigenvalues come from the trace and determinant:

```math
\operatorname{tr} W = 1.35, \qquad \det W = 0.7(0.65) - (0.2)(-0.15) = 0.485
```

```math
\lambda = \frac{1.35 \pm \sqrt{1.35^2 - 4(0.485)}}{2} = 0.675 \pm 0.171i
```

| Quantity | Value|
|:--|:--|
| ``\lvert\lambda\rvert = \sqrt{\det W}`` | $(round(ii_mod; digits=4)) |
| Rotation per step, ``\arg\lambda`` | $(round(rad2deg(ii_angle); digits=2))° |
| Half-life, ``\ln 2 / \ln(1/\lvert\lambda\rvert)`` | $(round(log(2) / log(1 / ii_mod); digits=2)) steps |
| Period of the spiral, ``2\pi / \arg\lambda`` | $(round(2π / ii_angle; digits=1)) steps |

**Prediction:** once the extra pulse has entered, the gap between A and B should shrink by a factor of about ``0.696`` per step. The dashed curve below is that prediction, started from the measured gap at the pulse.
"""
end

# ╔═╡ 59001ac9-4063-49bc-a5b0-0a2d35d14880
let
    t0 = ii_pulse_time
    times = 0:ii_T
    envelope_t = t0:ii_T
    envelope = ii_dist[t0 + 1] .* ii_mod .^ (envelope_t .- t0)
    p = plot(times, ii_dist; label="Measured distance ‖x_A − x_B‖", color=:purple,
        linewidth=3, fillrange=0, fillalpha=0.10, xlabel="Time step",
        ylabel="Euclidean distance", title="Does the eigenvalue predict the forgetting rate?",
        ylims=(0, max(0.1, 1.2 * maximum(ii_dist))))
    plot!(p, envelope_t, envelope; label="Eigenvalue prediction  |λ|^(t − t₀)",
        color=:black, linestyle=:dash, linewidth=2)
    vline!(p, [t0]; color=:gray, linestyle=:dot, label="Extra pulse")

    # Divide out the prediction so the small oscillation becomes visible.
    lin_A = run_reservoir(ii_A, w2, W2; linear=true)
    lin_B = run_reservoir(ii_B, w2, W2; linear=true)
    lin_dist = [norm(lin_A[:, t] - lin_B[:, t]) for t in 1:(ii_T + 1)]
    ks = envelope_t .- t0
    ratio_tanh = ii_dist[envelope_t .+ 1] ./ (ii_dist[t0 + 1] .* ii_mod .^ ks)
    ratio_lin = lin_dist[envelope_t .+ 1] ./ (lin_dist[t0 + 1] .* ii_mod .^ ks)
    q = plot(ks, ratio_lin; color=:black, linewidth=2, marker=:circle, markersize=2.5,
        label="linear reservoir", xlabel="Steps after the extra pulse",
        ylabel="Measured ÷ prediction", title="The hidden wiggle",
        ylims=(0.5, 1.15), legend=:bottomright)
    plot!(q, ks, ratio_tanh; color=:purple, linewidth=2.5, marker=:circle, markersize=2.5,
        label="tanh reservoir")
    hline!(q, [1.0]; color=:gray, linestyle=:dot, label="exact match")
    plot(p, q; layout=(1, 2), size=(1000, 380))
end

# ╔═╡ 5b4c8012-ede7-4d0c-bfb8-8309fadb8908
md"""
**Reading it:** on the left the measured curve decays smoothly and sits a little below the dashed prediction. There *is* a wiggle, but by the time it would show, the distance is already tiny, so a linear axis flattens it. The right panel divides the measured distance by ``|\lambda|^{t-t_0}``, which makes the wiggle visible.

- **The ratio oscillates with a period of about 12 steps,** half the spiral's 25-step period. ``W`` is not symmetric, so its eigen-directions are not perpendicular, and the distance shrinks faster in some orientations than others. The orientation pattern repeats every half-turn.
- **The black (linear) curve dips below 1 even without any tanh.** The gap starts out pointing in a direction that shrinks faster than average. ``|\lambda|^t`` is the long-run envelope, not an exact step-by-step prediction.
- **The purple (tanh) curve sits lower still.** A strong pulse partly saturates the neurons, and ``\tanh`` squashes the gap further. Lower the pulse strength and purple moves toward black.

Part VII comes back to why non-symmetric matrices behave this way.
"""

# ╔═╡ bef7e268-ffe9-46ab-a058-1ccace1d62e0
md"""
## III · Unrolling: the state as a stack of stamped inputs

For small inputs, ``\tanh(z) \approx z``. Drop it, and substitute the update into itself:

```math
\begin{aligned}
x_t &= w\,u_t + W x_{t-1} \\
    &= w\,u_t + W w\,u_{t-1} + W^2 x_{t-2} \\
    &= \sum_{k \ge 0} W^k w \; u_{t-k}
\end{aligned}
```

That last line is the main idea of the notebook. **The state is a sum of every past input, and input ``u_{t-k}`` is stamped onto its own fixed vector ``W^k w``.** Remembering ``u_{t-k}`` means a linear readout can pull that one coefficient back out of the sum.

For the 2-neuron reservoir, the stamp vectors spiral inward, which is the same curl as the phase-plane plot in Part II.
"""

# ╔═╡ b91dddd9-1389-4372-a341-738c837a7935
md"""
**Highlight stamp vector k =** $(@bind iii_k Slider(0:10, default=2, show_value=true))
"""

# ╔═╡ 89be9c1c-8eb5-440f-96f4-488157241955
let
    V = stamp_vectors(W2, w2, 11)
    p = plot(; xlims=(-1.15, 1.15), ylims=(-0.85, 0.85), aspect_ratio=:equal,
        xlabel="Neuron 1", ylabel="Neuron 2",
        title="Stamp vectors Wᵏw: where input u(t−k) lands in the state", legend=:topright)
    for k in 0:10
        highlight = (k == iii_k)
        plot!(p, [0, V[1, k+1]], [0, V[2, k+1]];
            arrow=true, color=highlight ? :crimson : :steelblue,
            alpha=highlight ? 1.0 : 0.45, linewidth=highlight ? 3.5 : 1.8,
            label=highlight ? "k = $k,  ‖Wᵏw‖ = $(round(norm(V[:, k+1]); digits=3))" : "")
    end
    plot!(p, V[1, :], V[2, :]; color=:gray, linestyle=:dot, label="tips, k = 0 … 10")
    p
end

# ╔═╡ 24114258-751b-4c83-89a0-47dc4ac87fc0
md"""
### Where does the linear picture hold?

The unrolled formula is exact for the linear update. The real reservoir applies ``\tanh``, which bends large values. Drive both with the same random input and raise the input gain to see where they separate.

**Input gain** $(@bind iii_gain Slider(0.1:0.1:3.0, default=0.3, show_value=true))
"""

# ╔═╡ b766ff10-b437-4db5-a511-49bbe060a724
begin
    iii_u = randn(MersenneTwister(5), 60)
    iii_X_tanh = run_reservoir(iii_gain .* iii_u, w2, W2)
    iii_X_lin = run_reservoir(iii_gain .* iii_u, w2, W2; linear=true)
    # Build the unrolled sum explicitly to confirm it matches the linear recursion.
    iii_unrolled = let
        T = length(iii_u)
        Vs = stamp_vectors(W2, w2, T)
        hcat(zeros(2), [sum(Vs[:, k+1] .* (iii_gain * iii_u[t - k]) for k in 0:(t-1)) for t in 1:T]...)
    end
    iii_recursion_gap = maximum(abs.(iii_unrolled .- iii_X_lin))
    iii_tanh_gap = norm(iii_X_tanh .- iii_X_lin) / max(norm(iii_X_lin), 1e-12)
    nothing
end

# ╔═╡ d9090b89-0655-4096-8f1a-8a1d93d20470
let
    t = 0:length(iii_u)
    p = plot(t, iii_X_lin[1, :]; label="Unrolled linear formula", color=:black,
        linestyle=:dash, linewidth=2, xlabel="Time step", ylabel="Neuron 1",
        title="Linear formula vs. real tanh reservoir (input gain = $(iii_gain))")
    plot!(p, t, iii_X_tanh[1, :]; label="Real tanh reservoir", color=:darkorange, linewidth=2.4)
    p
end

# ╔═╡ 7608d942-5d11-4a9d-9e6c-9992b5fb12e0
md"""
- The explicit sum ``\sum_k W^k w\,u_{t-k}`` and the linear recursion agree to within **$(@sprintf("%.1e", iii_recursion_gap))**, rounding error only. Unrolling is exact.
- At gain **$(iii_gain)**, the tanh reservoir differs from the linear formula by **$(round(100 * iii_tanh_gap; digits=1))%** (relative norm over the whole run).

Small gain keeps the neurons in the region where ``\tanh(z)\approx z``, so the linear analysis describes the real reservoir. Large gain pushes them into saturation, and the analysis becomes an approximation.
"""

# ╔═╡ e41686cd-6616-4227-9737-14726c167229
md"""
## IV · Eigenmodes: why echoes fade and spiral

Now scale up to a 60-neuron reservoir. Write ``W = V\Lambda V^{-1}`` and change coordinates to ``z = V^{-1}x``. In the linear regime every coordinate evolves on its own:

```math
z_{i,t} = \lambda_i\, z_{i,t-1} + (V^{-1}w)_i\, u_t
```

Each mode is a **leaky integrator** (real ``\lambda``) or a **damped oscillator** (complex ``\lambda``). ``\lvert\lambda_i\rvert`` sets how fast it fades; ``\arg\lambda_i`` sets how fast it rotates. The spectral radius ``\rho = \max_i\lvert\lambda_i\rvert`` is simply the slowest mode.

This is the same reservoir as the memory experiment in Part V (seed 447). The slider rescales ``W``, which moves every eigenvalue in or out along its ray.

**Spectral radius ρ** $(@bind iv_radius Slider(0.1:0.05:1.4, default=0.9, show_value=true))
"""

# ╔═╡ de0279e1-7f9a-4098-8df0-5f2595f19a51
begin
    iv_base = make_reservoir(60; spectral_radius=1.0, sparsity=0.85, seed=447)
    iv_Win = (randn(MersenneTwister(446), 100) .* 0.35)[1:60]
    iv_W = iv_radius .* iv_base
    iv_lambda = eigvals(iv_W)
    nothing
end

# ╔═╡ cd73de00-81a0-4a05-ace9-da661dcf884c
let
    θ = range(0, 2π; length=300)
    p = scatter(real.(iv_lambda), imag.(iv_lambda); markersize=4, color=:steelblue,
        label="eigenvalues of W", xlabel="Re λ", ylabel="Im λ",
        title="Eigenvalue cloud (ρ = $(iv_radius))", aspect_ratio=:equal,
        xlims=(-1.5, 1.5), ylims=(-1.5, 1.5), legend=:topright, size=(560, 520))
    plot!(p, cos.(θ), sin.(θ); color=:black, linestyle=:dash, label="unit circle")
    plot!(p, iv_radius .* cos.(θ), iv_radius .* sin.(θ); color=:crimson, alpha=0.6,
        label="radius ρ")
    p
end

# ╔═╡ e01c683e-99a4-4df0-9de3-a361c0099eba
begin
    function iv_impulse_norms(radius; steps=80, linear=false)
        u = zeros(steps)
        u[1] = 1.0
        X = run_reservoir(u, iv_Win, radius .* iv_base; linear=linear)
        [max(norm(X[:, t+1]), 1e-16) for t in 1:steps]
    end
    iv_radii = unique([0.2, 0.8, 1.1, iv_radius])
    nothing
end

# ╔═╡ 864fa3f3-eab0-4e9b-a5ed-0de47db4304d
let
    steps = 80
    colors = [:gray, :steelblue, :darkorange, :crimson]
    p = plot(; yscale=:log10, xlabel="Steps after the impulse", ylabel="State size ‖xₜ‖",
        title="Impulse responses of the real tanh reservoir", legend=:bottomleft,
        ylims=(1e-12, 1e2))
    for (i, r) in enumerate(iv_radii)
        norms = iv_impulse_norms(r; steps=steps)
        plot!(p, 1:steps, norms; color=colors[min(i, 4)], label="ρ = $(r)")
        plot!(p, 1:steps, norms[1] .* r .^ (0:steps-1); color=colors[min(i, 4)],
            linestyle=:dot, alpha=0.7, label="")
    end
    p
end

# ╔═╡ 90624fe3-6b82-46c9-982f-b0f1423674a6
md"""
**Reading it:** solid lines are the real reservoir; dotted lines are ``\rho^t`` from the same starting size. On a log scale a slope of ``\ln\rho`` is a straight line, so in the linear regime the two should run parallel once the slowest mode takes over. For ``\rho > 1`` the linear prediction keeps growing while the tanh reservoir levels off. Part VII looks at why.
"""

# ╔═╡ 8350a73f-7aac-419f-bb75-9e0fed1d9d16
let
    λs = filter(λ -> imag(λ) >= -1e-12, iv_lambda)
    λs = sort(λs; by=abs, rev=true)[1:min(6, length(λs))]
    rows = String[]
    for λ in λs
        m = abs(λ)
        τ = m < 1 ? @sprintf("%.1f", -1 / log(m)) : "does not decay"
        rot = rad2deg(abs(angle(λ)))
        per = abs(angle(λ)) > 1e-9 ? @sprintf("%.1f", 2π / abs(angle(λ))) : "none (real)"
        push!(rows, "| $(round(m; digits=3)) | $(τ) | $(round(rot; digits=1))° | $(per) |")
    end
    Markdown.parse("""
    ### The six slowest modes (ρ = $(iv_radius))

    Timescale ``\\tau = -1/\\ln\\lvert\\lambda\\rvert`` is the number of steps for the mode to shrink by a factor of ``e``.

    | ``\\lvert\\lambda\\rvert`` | Timescale τ (steps) | Rotation per step | Period (steps) |
    |:--|:--|:--|:--|
    $(join(rows, "\n"))
    """)
end

# ╔═╡ 93550840-067f-4cfc-8e1f-d3d9849acfb5
md"""
## V · The memory budget: total memory = N

This is the main result. Feed the reservoir independent random inputs with variance ``\sigma^2``. The best linear readout for delay ``k`` reconstructs ``u_{t-k}`` with squared correlation

```math
MC_k = (W^k w)^{\top}\, C^{-1}\, (W^k w),
\qquad
C = \sum_{j \ge 0} W^j w\, w^{\top} (W^j)^{\top},
```

where ``C`` is the state covariance divided by ``\sigma^2``. Now add up the memory over every delay:

```math
\sum_{k \ge 0} MC_k
= \operatorname{tr}\!\Big(C^{-1} \sum_{k \ge 0} W^k w\, w^{\top} (W^k)^{\top}\Big)
= \operatorname{tr}\!\big(C^{-1} C\big)
= \operatorname{tr}(I_N) = N.
```

The one assumption is that ``C`` is invertible, which holds when the stamp vectors span all ``N`` directions. **A linear reservoir with ``N`` neurons has exactly ``N`` units of memory to spend across all delays.** This is Jaeger's memory-capacity result.
"""

# ╔═╡ d1711cbd-2106-419e-840d-31b5397a7623
let
    mc = theory_memory(W2, w2, 200)
    rows = join(["| $(k) | $(round(mc[k+1]; digits=3)) |" for k in 0:8], "\n")
    Markdown.parse("""
    ### Check on the 2-neuron reservoir

    | Delay ``k`` | ``MC_k`` |
    |:--|:--|
    $(rows)
    | … | … |
    | **Sum over k = 0 … 199** | **$(round(sum(mc); digits=4))** |

    Two neurons, total memory 2, just as the trace argument says.
    """)
end

# ╔═╡ 85f184e0-b464-4554-b675-299b0c83e786
md"""
### Theory vs. experiment

The bars repeat the original memory experiment: a real tanh reservoir, held-out squared correlation for each delay. The new layers are the **same reservoir run without tanh** (line) and the **exact linear theory** (dots). The sliders match the original notebook, except that ρ stays below 1 because the theory needs the echoes to fade.

**Reservoir size N** $(@bind v_n Slider(20:20:100, default=60, show_value=true))

**Spectral radius ρ** $(@bind v_radius Slider(0.1:0.05:0.95, default=0.9, show_value=true))

**Maximum delay K** $(@bind v_maxdelay Slider(10:5:60, default=40, show_value=true))
"""

# ╔═╡ b7a1774f-1a42-421e-aba4-c70ee306f0c4
begin
    v_u = randn(MersenneTwister(445), 1450)
    v_Win = (randn(MersenneTwister(446), 100) .* 0.35)[1:v_n]
    v_W = v_radius .* make_reservoir(v_n; spectral_radius=1.0, sparsity=0.85, seed=447)
    v_X_tanh = run_reservoir(v_u, v_Win, v_W)
    v_X_lin = run_reservoir(v_u, v_Win, v_W; linear=true)
    v_mc_tanh = memory_curve(v_u, v_X_tanh; max_delay=v_maxdelay, ridge=1e-3)
    v_mc_lin = memory_curve(v_u, v_X_lin; max_delay=v_maxdelay, ridge=1e-8)
    v_mc_theory_all = theory_memory(v_W, v_Win, 600)
    v_mc_theory = v_mc_theory_all[2:v_maxdelay+1]      # delays 1 … K
    nothing
end

# ╔═╡ 2475263c-7854-4014-aded-c86a9f4fb02b
let
    ks = 1:v_maxdelay
    p = bar(ks, v_mc_tanh; bar_width=0.8, color=:steelblue, alpha=0.75,
        label="measured, tanh reservoir", xlabel="Delay k (steps into the past)",
        ylabel="Squared correlation  MCₖ", ylims=(0, 1.08),
        title="Memory per delay: theory vs. experiment (N = $(v_n), ρ = $(v_radius))",
        legend=:topright)
    plot!(p, ks, v_mc_lin; color=:darkorange, linewidth=2.5, label="measured, linear reservoir")
    scatter!(p, ks, v_mc_theory; color=:black, markersize=3.5, label="exact linear theory")
    p
end

# ╔═╡ d9814559-3a9a-4a39-a261-e34a7b6bc3c6
md"""
| Total over delays 1 … $(v_maxdelay) | Value |
|:--|:--|
| Exact linear theory | $(round(sum(v_mc_theory); digits=2)) |
| Measured, linear reservoir | $(round(sum(v_mc_lin); digits=2)) |
| Measured, tanh reservoir | $(round(sum(v_mc_tanh); digits=2)) |
| Exact theory, **all** delays k ≥ 0 | $(round(sum(v_mc_theory_all); digits=2)) |
| The promised budget N | $(v_n) |

Notice that even the exact theory, summed over every delay, comes out **below N** for larger reservoirs. The proof says it should equal ``N``. Part VI tracks down where the missing memory went.
"""

# ╔═╡ 66eebc57-8f4e-4b4f-8041-f5ee8bae8e66
md"""
## VI · Why the measurements fall short of N

The proof promises ``N``. The original bar chart gave far less. Here we find out which losses matter, using the 60-neuron reservoir at ρ = 0.9 and delays up to 80. Each checkbox removes one source of loss.

$(@bind vi_linear CheckBox(default=false)) **Remove the tanh** (linear update)

$(@bind vi_tiny_ridge CheckBox(default=false)) **Nearly remove ridge** (λ = 10⁻⁸ instead of 10⁻³)

$(@bind vi_long CheckBox(default=false)) **Use more data** (10,000 steps instead of 1,450)

$(@bind vi_k0 CheckBox(default=false)) **Count delay k = 0** (the current input)
"""

# ╔═╡ 8c53765f-4ec0-4954-bf8b-2a6aab74fe57
begin
    vi_N = 60
    vi_K = 80
    vi_W = make_reservoir(vi_N; spectral_radius=0.9, sparsity=0.85, seed=447)
    vi_Win = (randn(MersenneTwister(446), 100) .* 0.35)[1:vi_N]
    vi_u_long = randn(MersenneTwister(445), 10_000)
    vi_u_short = randn(MersenneTwister(445), 1450)

    function vi_run(; linear, tiny_ridge, long, k0)
        u = long ? vi_u_long : vi_u_short
        X = run_reservoir(u, vi_Win, vi_W; linear=linear)
        memory_curve(u, X; max_delay=vi_K, min_delay=k0 ? 0 : 1,
            ridge=tiny_ridge ? 1e-8 : 1e-3)
    end

    vi_curve = vi_run(; linear=vi_linear, tiny_ridge=vi_tiny_ridge, long=vi_long, k0=vi_k0)
    vi_theory_total = sum(theory_memory(vi_W, vi_Win, 600))
    nothing
end

# ╔═╡ b2c55523-807c-4e30-a598-d0dbccbfd2ec
let
    ks = (vi_k0 ? 0 : 1):vi_K
    p = bar(ks, vi_curve; bar_width=0.85, color=:steelblue, label="measured MCₖ",
        xlabel="Delay k", ylabel="Squared correlation", ylims=(0, 1.08),
        title="Total measured memory = $(round(sum(vi_curve); digits=2))   (budget N = $(vi_N))")
    p
end

# ╔═╡ 66e61127-e26b-424a-8e0d-8d877a98b9ac
md"""
### Which loss matters most?

The panel above changes one setting at a time. To compare all 16 combinations at once, tick the box. It runs 16 reservoirs, half of them on 10,000 steps, so it takes a few seconds.

$(@bind vi_run_all CheckBox(default=false)) **Run all 16 combinations**
"""

# ╔═╡ d4f398ee-4b5c-4a95-b3d9-18086edd77d8
begin
    vi_results = if vi_run_all
        res = [(linear=linear, tiny=tiny, long=long, k0=k0,
                total=sum(vi_run(; linear=linear, tiny_ridge=tiny, long=long, k0=k0)))
               for linear in (false, true) for tiny in (false, true)
               for long in (false, true) for k0 in (false, true)]
        sort(res; by=r -> r.total, rev=true)
    else
        nothing
    end
    nothing
end

# ╔═╡ 265c28ea-0879-4955-825f-f87c44df8a13
if vi_results === nothing
    md"*Tick the box above to run the 16-way comparison.*"
else
    let
        effect(f) = mean(r.total for r in vi_results if f(r)) -
                    mean(r.total for r in vi_results if !f(r))
        effects = sort([
            ("Remove the tanh", effect(r -> r.linear)),
            ("Nearly remove ridge", effect(r -> r.tiny)),
            ("Use more data", effect(r -> r.long)),
            ("Count delay k = 0", effect(r -> r.k0)),
        ]; by=e -> abs(e[2]), rev=true)
        lin_min = minimum(r.total for r in vi_results if r.linear)
        tanh_max = maximum(r.total for r in vi_results if !r.linear)
        best = vi_results[1].total
        rows = join(["| $(r.linear ? "linear" : "tanh") | $(r.tiny ? "10⁻⁸" : "10⁻³") | $(r.long ? "10,000" : "1,450") | $(r.k0 ? "yes" : "no") | $(round(r.total; digits=2)) |"
                     for r in vi_results], "\n")
        effect_rows = join(["| $(e[1]) | $(e[2] >= 0 ? "+" : "")$(round(e[2]; digits=2)) |" for e in effects], "\n")
        verdict = lin_min > tanh_max ?
            "Every linear row beats every tanh row, so for this reservoir the tanh is the dominant loss." :
            "The linear and tanh rows overlap, so no single factor dominates cleanly."
        Markdown.parse("""
        ### All 16 combinations, best first

        | Update | Ridge λ | Steps | Count k = 0 | Total memory |
        |:--|:--|:--|:--|:--|
        $(rows)

        ### Average effect of each change

        Each number is the average total with that change, minus the average without it, over the other 8 combinations.

        | Change | Average gain in total memory |
        |:--|:--|
        $(effect_rows)

        **Reading the tables:** the largest single effect is **$(effects[1][1])**, worth about $(round(abs(effects[1][2]); digits=1)) units on average. $(verdict) Counting delay 0 should add close to one unit, since the current input is almost perfectly decodable.

        But even the best row ($(round(best; digits=1))) and the exact linear theory ($(round(vi_theory_total; digits=1)), computed in ordinary Float64 arithmetic) stop short of N = $(vi_N). Something besides tanh, ridge, and data is eating memory.
        """)
    end
end

# ╔═╡ f5ee8c72-98e6-45b7-a1cd-7be8a7d83351
md"""
### The hidden cost: stamp vectors line up

Repeated multiplication by ``W`` pulls every vector toward the slowest eigen-directions. So ``W^k w`` and ``W^{k+1} w`` point in more and more similar directions as ``k`` grows, and telling them apart takes more and more numerical precision.
"""

# ╔═╡ ed4d19b8-85dc-4a68-8db5-4088754e64f4
let
    K = 60
    V = stamp_vectors(vi_W, vi_Win, K + 1)
    angles = [rad2deg(acos(clamp(dot(V[:, k], V[:, k+1]) / (norm(V[:, k]) * norm(V[:, k+1])), -1, 1)))
              for k in 1:K]
    Vn = V ./ sqrt.(sum(abs2, V; dims=1))
    conds = [min(cond(Vn[:, 1:k]), 1e30) for k in 1:K]   # cap Inf for the log axis
    p1 = plot(0:K-1, angles; color=:darkorange, marker=:circle, markersize=2,
        xlabel="Delay k", ylabel="Degrees", label="angle between Wᵏw and Wᵏ⁺¹w",
        title="Consecutive stamp vectors", ylims=(0, maximum(angles) * 1.1))
    p2 = plot(1:K, conds; yscale=:log10, color=:crimson, linewidth=2.5,
        xlabel="Number of stamp vectors kept", ylabel="Condition number",
        label="cond([w, Ww, …, Wᵏ⁻¹w])", title="How hard they are to separate")
    hline!(p2, [1 / eps(Float64)]; color=:black, linestyle=:dash,
        label="1 / machine epsilon ≈ 4.5×10¹⁵")
    plot(p1, p2; layout=(1, 2), size=(980, 380), legend=:topleft)
end

# ╔═╡ 33288e16-ebe8-4fa9-9c24-c1ae7d510557
md"""
Once the condition number passes about ``10^{16}``, Float64 arithmetic cannot distinguish the newest directions from combinations of the older ones. The memory is there in exact arithmetic. It is just not recoverable at 16 digits of precision.

**Test:** Julia can run the same formula in high-precision `BigFloat` arithmetic. Tick the box to compute a 20-neuron reservoir at ρ = 0.9 both ways. The high-precision run takes several seconds.

$(@bind vi_run_big CheckBox(default=false)) **Run the high-precision check**
"""

# ╔═╡ 7776c655-7c4e-4248-b151-5fff42969a50
if !vi_run_big
    md"*Tick the box above to run the high-precision check.*"
else
    let
        n = 20
        Wf = make_reservoir(n; spectral_radius=0.9, sparsity=0.85, seed=447)
        wf = (randn(MersenneTwister(446), 100) .* 0.35)[1:n]
        float_total = sum(theory_memory(Wf, wf, 600))
        big_total = setprecision(BigFloat, 256) do
            sum(theory_memory(big.(Wf), big.(wf), 1500; tol=big"1e-60", maxterms=5000))
        end
        md"""
| Arithmetic | Total memory, N = $(n) |
|:--|:--|
| Float64 (≈ 16 digits) | $(round(float_total; digits=4)) |
| BigFloat (256 bits, ≈ 77 digits) | $(round(Float64(big_total); digits=4)) |

With enough precision the total returns to ``N``. So the gap in the exact theory is a precision limit, not a flaw in the proof. A real reservoir also has noise, which plays the same role as limited precision: it drowns out the directions that are nearly parallel to others.
"""
    end
end

# ╔═╡ 7f45b096-d380-4b73-8446-ab8c82e26123
md"""
## VII · Spectral radius isn't the guarantee

The common rule is "keep ``\rho(W) < 1``." But ``\rho`` describes what happens after many steps. The **echo state property** (the reservoir eventually forgets its starting state) has a cleaner sufficient condition: the largest singular value ``\sigma_{\max}(W) < 1``. Because ``\tanh`` never stretches distances,

```math
\lVert x_t - x_t' \rVert \le \sigma_{\max}(W)\, \lVert x_{t-1} - x_{t-1}' \rVert,
```

so two different starting states are pulled together on *every* step. For a symmetric matrix ``\sigma_{\max} = \rho``. For a non-symmetric (non-normal) one, ``\sigma_{\max}`` can be larger.

**Our 2-neuron reservoir:** ``\rho = `` $(round(maximum(abs.(eigvals(W2))); digits=3)) but ``\sigma_{\max} = `` $(round(opnorm(W2); digits=3)). It is mildly non-normal.
"""

# ╔═╡ a9f5307c-8ece-48b0-af29-a9f1ced66b44
md"""
### Same eigenvalues, different behavior

Both matrices below have the double eigenvalue 0.9, so both have ``\rho = 0.9``. The second one adds a shear ``s`` above the diagonal.

```math
A_{\text{normal}} = \begin{bmatrix} 0.9 & 0 \\ 0 & 0.9 \end{bmatrix}, \qquad
A_{\text{shear}} = \begin{bmatrix} 0.9 & s \\ 0 & 0.9 \end{bmatrix}
```

**Shear s** $(@bind vii_shear Slider(0.0:0.25:3.0, default=1.0, show_value=true))
"""

# ╔═╡ 4a41f8e4-d4d6-4278-889b-5123e842997d
let
    A_normal = [0.9 0.0; 0.0 0.9]
    A_shear = [0.9 vii_shear; 0.0 0.9]
    ks = 0:40
    n_normal = [opnorm(A_normal^k) for k in ks]
    n_shear = [opnorm(A_shear^k) for k in ks]
    p = plot(ks, n_shear; color=:crimson, linewidth=3,
        label="‖Aᵏ‖, shear s = $(vii_shear)   (σ_max = $(round(opnorm(A_shear); digits=2)))",
        xlabel="Power k", ylabel="Largest possible growth  ‖Aᵏ‖",
        title="Both matrices have ρ = 0.9", legend=:topright)
    plot!(p, ks, n_normal; color=:steelblue, linewidth=2.5, label="‖Aᵏ‖, normal  (σ_max = 0.9)")
    plot!(p, ks, 0.9 .^ ks; color=:black, linestyle=:dash, label="ρᵏ = 0.9ᵏ")
    hline!(p, [1.0]; color=:gray, linestyle=:dot, label="")
    p
end

# ╔═╡ cfd8c364-eab4-4bd6-b528-ea79511070a7
md"""
With shear, ``A^k = 0.9^k I + k\,s\,0.9^{k-1} E``, where ``E`` has a single 1 in the top-right corner, so the norm **grows for several steps before the ``0.9^k`` factor wins**. The eigenvalues alone cannot see this. In a reservoir, that transient growth can push neurons into saturation, or amplify a disturbance well past what ``\rho`` suggests.

### What about ρ > 1?

Linear analysis says anything above 1 blows up. The real reservoir does not, because ``\tanh`` caps every neuron at ±1. Here is the 60-neuron reservoir from Part IV at ρ = 1.2, linear vs. tanh.
"""

# ╔═╡ b76dc0c3-b078-42db-b03e-53cf192f09a9
let
    steps = 60
    lin = iv_impulse_norms(1.2; steps=steps, linear=true)
    nonlin = iv_impulse_norms(1.2; steps=steps, linear=false)
    p = plot(1:steps, lin; yscale=:log10, color=:black, linestyle=:dash, linewidth=2,
        label="linear update", xlabel="Steps after the impulse", ylabel="State size ‖xₜ‖",
        title="ρ = 1.2: the linear model explodes, the tanh reservoir does not",
        legend=:topleft)
    plot!(p, 1:steps, nonlin; color=:darkorange, linewidth=2.5, label="tanh reservoir")
    hline!(p, [sqrt(60)]; color=:gray, linestyle=:dot, label="maximum possible, √N")
    p
end

# ╔═╡ 4242c225-83e2-465a-b654-0600c8fb4456
md"""
The tanh reservoir stays bounded, but that is not the same as staying useful. A reservoir at ρ > 1 may settle into self-sustained activity that no longer depends on the input, which breaks the echo state property. Whether ρ > 1 helps depends on how strongly the input drives the neurons. That question stays open for me: it is exactly where the linear picture runs out.
"""

# ╔═╡ 2edc49c1-f71b-4135-ac06-43b173f29c6a
md"""
## VIII · Reading a trained ESN

Substitute the unrolled state into the readout ``y_t = W_{\mathrm{out}} x_t``:

```math
y_t = \sum_{k \ge 0} h_k\, u_{t-k},
\qquad
h_k = W_{\mathrm{out}} W^k w.
```

The vector ``h`` is the trained model's **impulse response**: how much the prediction depends on the input from ``k`` steps ago. It turns the readout from a list of 80 opaque numbers into a plot we can check.

The task is the one from the original notebook:

```math
y_t = 0.65\,u_{t-2} + 0.25\,u_{t-5} + 0.10\,\sin(2u_{t-1})
```

A well-trained readout should put weight about 0.65 on delay 2 and about 0.25 on delay 5. The sine term contributes a smaller, averaged slope at delay 1.
"""

# ╔═╡ ba5c875c-d7aa-4208-acff-b0f0f79edc82
md"""
**Spectral radius ρ** $(@bind viii_radius Slider(0.2:0.1:1.3, default=0.9, show_value=true))

**Ridge λ** $(@bind viii_ridge Slider([1e-5, 1e-4, 1e-3, 1e-2, 1e-1], default=1e-3, show_value=true))

**Input gain multiplier** $(@bind viii_gain Slider(0.25:0.25:3.0, default=1.0, show_value=true))
"""

# ╔═╡ a60741f3-1075-45b0-b0ac-debe7aa95416
begin
    viii_N = 80
    viii_u = randn(MersenneTwister(809), 1600) .* 0.75
    viii_Win = viii_gain .* (randn(MersenneTwister(810), viii_N) .* 0.45)
    viii_W = viii_radius .* make_reservoir(viii_N; spectral_radius=1.0, seed=811, sparsity=0.85)
    viii_X = run_reservoir(viii_u, viii_Win, viii_W)
    viii_t = collect(105:length(viii_u))
    viii_y = [0.65 * viii_u[t-2] + 0.25 * viii_u[t-5] + 0.10 * sin(2 * viii_u[t-1]) for t in viii_t]
    viii_states = viii_X[:, viii_t .+ 1]
    viii_split = floor(Int, 0.65 * length(viii_t))
    viii_Wout = train_readout(viii_states[:, 1:viii_split], viii_y[1:viii_split]; ridge=viii_ridge)
    viii_yhat = vec(predict_readout(viii_Wout, viii_states[:, viii_split+1:end]))
    viii_true = viii_y[viii_split+1:end]

    # Memoryless baseline: current input only.
    viii_base_feats = reshape(viii_u[viii_t], 1, :)
    viii_base_out = train_readout(viii_base_feats[:, 1:viii_split], viii_y[1:viii_split]; ridge=viii_ridge)
    viii_base_hat = vec(predict_readout(viii_base_out, viii_base_feats[:, viii_split+1:end]))

    # Best purely linear model of the past: ridge on u_t, …, u_{t-15} directly.
    viii_fir_feats = reduce(vcat, (reshape(viii_u[viii_t .- k], 1, :) for k in 0:15))
    viii_fir_out = train_readout(viii_fir_feats[:, 1:viii_split], viii_y[1:viii_split]; ridge=1e-6)
    viii_fir_hat = vec(predict_readout(viii_fir_out, viii_fir_feats[:, viii_split+1:end]))

    rmse(a, b) = sqrt(mean((a .- b) .^ 2))
    viii_rmse_esn = rmse(viii_yhat, viii_true)
    viii_rmse_base = rmse(viii_base_hat, viii_true)
    viii_rmse_fir = rmse(viii_fir_hat, viii_true)
    nothing
end

# ╔═╡ 5ec0c260-7f98-40a6-a73c-49ea44371ff3
let
    seg = 1:100
    p = plot(seg, viii_true[seg]; color=:black, linewidth=3, label="true target",
        xlabel="Held-out sample", ylabel="Target / prediction",
        title="Predictions on held-out data")
    plot!(p, seg, viii_yhat[seg]; color=:royalblue, label="ESN readout")
    plot!(p, seg, viii_base_hat[seg]; color=:darkorange, linestyle=:dash, linewidth=1.8,
        label="memoryless baseline")
    p
end

# ╔═╡ db4c9492-bf5f-45e2-b1d0-6d9c18bee074
begin
    # Formula: h_k = W_out W^k w (linearization around the zero state).
    viii_K = 12
    viii_w_out = vec(viii_Wout[1, 1:viii_N])              # drop the bias column
    viii_h_formula = [dot(viii_w_out, v) for v in eachcol(stamp_vectors(viii_W, viii_Win, viii_K))]

    # Probe: nudge one input in the actual driven reservoir and watch the output move.
    function viii_probe(u, Win, W, w_out, K; eps=1e-3, starts=300:100:1400)
        acc = zeros(K)
        X = run_reservoir(u, Win, W)
        for t0 in starts
            u2 = copy(u)
            u2[t0] += eps
            X2 = run_reservoir(u2[1:t0+K], Win, W)
            for k in 0:K-1
                acc[k+1] += dot(w_out, X2[:, t0+k+1] .- X[:, t0+k+1]) / eps
            end
        end
        acc ./ length(starts)
    end
    viii_h_probe = viii_probe(viii_u, viii_Win, viii_W, viii_w_out, viii_K)
    nothing
end

# ╔═╡ ea9e7ab5-730b-49dc-a577-c324694baad6
let
    ks = 0:viii_K-1
    p = bar(ks .- 0.2, viii_h_probe; bar_width=0.38, color=:royalblue,
        label="probed: nudge uₜ₋ₖ in the real reservoir",
        xlabel="Delay k", ylabel="Weight on uₜ₋ₖ",
        title="The trained ESN's impulse response", legend=:topright)
    bar!(p, ks .+ 0.2, viii_h_formula; bar_width=0.38, color=:lightgray,
        label="formula: W_out Wᵏ w")
    scatter!(p, [1, 2, 5], [0.2 * exp(-2 * 0.75^2), 0.65, 0.25]; color=:crimson,
        marker=:star5, markersize=9, label="true weights (k = 1 is the sine's average slope)")
    hline!(p, [0]; color=:black, linewidth=0.8, label="")
    p
end

# ╔═╡ 7383d496-000e-45d0-9798-5d060397a31d
md"""
**Two ways to read the readout:**

- The **probe** asks the real, nonlinear reservoir what happens to the output when one past input is nudged. It is the honest local impulse response.
- The **formula** ``W_{\mathrm{out}}W^k w`` uses the linear model around the zero state. It is cheaper and usually has the right shape, but the driven tanh reservoir never sits at zero, so the heights can be off.

When the probe shows two clean spikes at delays 2 and 5, the ESN has learned what the target says. That is a check we could not do by staring at ``W_{\mathrm{out}}``.

### What the linear view misses

| Model | Held-out RMSE |
|:--|:--|
| Memoryless baseline (``u_t`` only) | $(round(viii_rmse_base; digits=4)) |
| Best linear model of the past (ridge on ``u_t, \dots, u_{t-15}``) | $(round(viii_rmse_fir; digits=4)) |
| ESN readout | $(round(viii_rmse_esn; digits=4)) |

A purely linear model can never capture the ``\sin(2u_{t-1})`` term exactly, so its error has a floor. The ESN can beat that floor only through the ``\tanh``. Raise the input gain and watch the tradeoff: more gain gives more nonlinearity for the sine term, but Part VI showed that nonlinearity costs memory.
"""

# ╔═╡ d61b5e08-eea3-4d4e-8bed-5b6594a4d29c
md"""
## IX · The demos, reread

The two larger experiments from the original notebook, shortened. Each one now ends with what it says about where the memory lives.

### Bouncing ball behind a wall

A ball bounces around the unit square and disappears behind a central wall. The reservoir sees ``(x, y, \text{visible})`` each frame, with zeros while the ball is hidden. One readout predicts the current position and the next 12.
"""

# ╔═╡ 32e4034c-cb34-4cea-9c31-b9301543c8ef
begin
    function ball_reflect(z)
        q = mod(z, 2.0)
        q <= 1.0 ? q : 2.0 - q
    end

    function ball_generate(rng, T)
        x0 = rand(rng) * 0.6 + 0.2
        y0 = rand(rng) * 0.6 + 0.2
        vx = (rand(rng, Bool) ? 1 : -1) * (0.015 + 0.025 * rand(rng))
        vy = (rand(rng, Bool) ? 1 : -1) * (0.012 + 0.025 * rand(rng))
        P = zeros(2, T)
        for t in 1:T
            P[1, t] = ball_reflect(x0 + vx * (t - 1))
            P[2, t] = ball_reflect(y0 + vy * (t - 1))
        end
        P
    end

    function ball_observations(P)
        O = zeros(3, size(P, 2))
        for t in axes(P, 2)
            x, y = P[:, t]
            if !(0.42 <= x <= 0.58)
                O[:, t] = [2x - 1, 2y - 1, 1.0]
            end
        end
        O
    end

    function ball_run(O, Win, W)
        n = size(W, 1)
        S = zeros(n + 1, size(O, 2))
        h = zeros(n)
        for t in axes(O, 2)
            h = tanh.(Win * O[:, t] + W * h)
            S[1:n, t] = h
            S[n+1, t] = 1.0
        end
        S
    end

    ball_H = 12
    ball_train_T = 90
    ball_n = 60
    ball_rng = MersenneTwister(12345)
    ball_paths = [ball_generate(ball_rng, ball_train_T + ball_H) for _ in 1:100]
    ball_test = ball_generate(MersenneTwister(98765), 120)

    ball_W, ball_Win = let
        rng = MersenneTwister(2026)
        W = randn(rng, ball_n, ball_n) .* (rand(rng, ball_n, ball_n) .< 0.12)
        W .*= 0.9 / maximum(abs.(eigvals(W)))
        W, 0.65 .* randn(rng, ball_n, 3)
    end

    ball_X, ball_Y = let
        Xs = Matrix{Float64}[]
        Ys = Matrix{Float64}[]
        for P in ball_paths
            S = ball_run(ball_observations(P), ball_Win, ball_W)
            ts = 13:ball_train_T
            Y = zeros(2 * (ball_H + 1), length(ts))
            for (j, t) in enumerate(ts), k in 0:ball_H
                Y[2k+1:2k+2, j] = P[:, t+k]
            end
            push!(Xs, S[:, ts])
            push!(Ys, Y)
        end
        hcat(Xs...), hcat(Ys...)
    end

    ball_Wout = transpose((ball_X * ball_X' + 1e-2 * I) \ (ball_X * ball_Y'))
    ball_test_obs = ball_observations(ball_test)
    ball_preds = ball_Wout * ball_run(ball_test_obs, ball_Win, ball_W)
    nothing
end

# ╔═╡ 0b6ec6f3-9efe-4fda-9eed-fcfc3f724926
md"""
**Current frame** $(@bind ix_frame Slider(15:100, default=35, show_value=true))

**Forecast horizon** $(@bind ix_horizon Slider(0:12, default=6, show_value=true))
"""

# ╔═╡ 44becdce-f4d4-45ec-8be4-0e7fc07991d4
let
    fc = reshape(ball_preds[:, ix_frame], 2, ball_H + 1)
    visible = ball_test_obs[3, ix_frame] > 0.5
    seen = [t for t in 1:ix_frame if ball_test_obs[3, t] > 0.5]
    p = plot(; xlims=(0, 1), ylims=(0, 1), aspect_ratio=:equal, legend=:outertopright,
        xlabel="x", ylabel="y",
        title=visible ? "Ball visible" : "Ball hidden: position comes from memory",
        size=(800, 520))
    plot!(p, Shape([0.42, 0.58, 0.58, 0.42], [0, 0, 1, 1]); color=:gray, fillalpha=0.22,
        linealpha=0, label="wall")
    scatter!(p, ball_test[1, seen], ball_test[2, seen]; color=:royalblue, alpha=0.35,
        markersize=3, label="visible history")
    plot!(p, fc[1, 1:ix_horizon+1], fc[2, 1:ix_horizon+1]; color=:darkorange, linestyle=:dash,
        marker=:circle, markersize=3, linewidth=3, label="ESN forecast")
    t_target = min(ix_frame + ix_horizon, size(ball_test, 2))
    scatter!(p, [ball_test[1, t_target]], [ball_test[2, t_target]]; color=:green,
        marker=:diamond, markersize=9, label="true position")
    p
end

# ╔═╡ 5b74c718-a2aa-416a-81f6-192bab215122
md"""
**Where the memory lives:** while the ball is hidden, the input is all zeros, exactly the "both reservoirs now receive zero" situation from Part I. The readout recovers the position from stamped *past* observations, ``\sum_k W^k W_{\mathrm{in}}\, o_{t-k}``. Velocity is the difference between two recent positions, so it too can be read from the stack of stamps. Forecasts degrade with horizon, and most visibly at bounces, which a linear readout of fading echoes has no easy way to represent.

### Lorenz attractor in autonomous mode

The reservoir learns one-step prediction of the Lorenz system. Then the true input is removed and the ESN's own prediction is fed back in.
"""

# ╔═╡ aa220078-503d-486b-8150-4585279e6933
begin
    function lorenz_deriv(s)
        x, y, z = s
        [10.0 * (y - x), x * (28.0 - z) - y, x * y - (8.0 / 3.0) * z]
    end

    function lorenz_rk4(s, dt)
        k1 = lorenz_deriv(s)
        k2 = lorenz_deriv(s + dt / 2 * k1)
        k3 = lorenz_deriv(s + dt / 2 * k2)
        k4 = lorenz_deriv(s + dt * k3)
        s + dt / 6 * (k1 + 2k2 + 2k3 + k4)
    end

    lorenz_data = let
        traj = zeros(3, 6000)
        s = [1.0, 1.0, 1.0]
        for _ in 1:1000
            s = lorenz_rk4(s, 0.01)
        end
        for t in 1:6000
            s = lorenz_rk4(lorenz_rk4(s, 0.01), 0.01)
            traj[:, t] = s
        end
        traj
    end

    lorenz_center = [0.0, 0.0, 25.0]
    lorenz_scale = [20.0, 30.0, 25.0]
    lorenz_U = (lorenz_data .- lorenz_center) ./ lorenz_scale
    lorenz_n = 120

    lorenz_Win, lorenz_W, lorenz_bias = let
        rng = MersenneTwister(2026)
        W = randn(rng, lorenz_n, lorenz_n) .* (rand(rng, lorenz_n, lorenz_n) .< 6.0 / lorenz_n)
        W .*= 0.9 / maximum(abs.(eigvals(W)))
        0.4 .* randn(rng, lorenz_n, 3), W, 0.15 .* randn(rng, lorenz_n)
    end

    lorenz_step(h, u) = tanh.(lorenz_Win * u + lorenz_W * h + lorenz_bias)
    lorenz_features(h) = vcat(1.0, h, h .^ 2)

    lorenz_Wout = let
        h = zeros(lorenz_n)
        for t in 1:299
            h = lorenz_step(h, lorenz_U[:, t])
        end
        ts = 300:3900
        X = zeros(2 * lorenz_n + 1, length(ts))
        Y = zeros(3, length(ts))
        for (j, t) in enumerate(ts)
            h = lorenz_step(h, lorenz_U[:, t])
            X[:, j] = lorenz_features(h)
            Y[:, j] = lorenz_U[:, t+1]
        end
        A = X * X'
        for i in 2:size(A, 1)
            A[i, i] += 1e-4
        end
        transpose(A \ (X * Y'))
    end

    lorenz_auto, lorenz_truth = let
        h = zeros(lorenz_n)
        for t in 4001:4100
            h = lorenz_step(h, lorenz_U[:, t])
        end
        L = 1000
        out = zeros(3, L)
        for j in 1:L
            pred = lorenz_Wout * lorenz_features(h)
            out[:, j] = pred
            h = lorenz_step(h, pred)
        end
        out .* lorenz_scale .+ lorenz_center, lorenz_data[:, 4101:5100]
    end
    lorenz_err = [norm(lorenz_auto[:, j] - lorenz_truth[:, j]) for j in 1:size(lorenz_auto, 2)]
    nothing
end

# ╔═╡ ed1ba5c8-c4ff-464e-9304-3fca9543c6c3
let
    common = (seriestype=:path3d, linewidth=1.2, xlims=(-30, 30), ylims=(-35, 35),
        zlims=(0, 60), camera=(45, 25), legend=false, xlabel="x", ylabel="y", zlabel="z")
    p1 = plot(lorenz_truth[1, :], lorenz_truth[2, :], lorenz_truth[3, :];
        color=:royalblue, title="True Lorenz", common...)
    p2 = plot(lorenz_auto[1, :], lorenz_auto[2, :], lorenz_auto[3, :];
        color=:darkorange, title="Autonomous ESN", common...)
    p3 = plot((1:length(lorenz_err)) .* 0.02, max.(lorenz_err, 1e-6); yscale=:log10,
        color=:darkorange, xlabel="Time after autonomous start",
        ylabel="3D position error", title="Losing the exact trajectory", legend=false)
    plot(p1, p2, p3; layout=@layout([a b; c]), size=(1000, 760))
end

# ╔═╡ b093e3b4-7df2-4c58-9c56-dc87f32efa03
md"""
**Where the memory lives:** in autonomous mode the output is fed back as input, so the reservoir becomes a *new* dynamical system. Ignoring the ``h^2`` features and the bias, the feedback adds ``W_{\mathrm{in}}`` times the linear part of ``W_{\mathrm{out}}`` to the recurrent matrix:

```math
h_{t+1} \approx \tanh\big((W + W_{\mathrm{in}} W_{\mathrm{out}}^{\text{lin}})\, h_t + \dots\big)
```

Training the readout has quietly reshaped the eigenvalues. The stretch plot below compares the frozen reservoir with this closed-loop matrix. It is a rough linearization, so read it as a hint rather than a proof.
"""

# ╔═╡ 8bb9c912-2286-4c53-b000-e394b870e4e1
let
    J = lorenz_W + lorenz_Win * Matrix(lorenz_Wout[:, 2:lorenz_n+1])
    λ_open = eigvals(lorenz_W)
    λ_closed = eigvals(J)
    θ = range(0, 2π; length=300)
    lim = max(1.3, 1.05 * maximum(abs.(λ_closed)))
    p = scatter(real.(λ_open), imag.(λ_open); color=:steelblue, markersize=3.5, alpha=0.7,
        label="frozen reservoir W", aspect_ratio=:equal, xlims=(-lim, lim), ylims=(-lim, lim),
        xlabel="Re λ", ylabel="Im λ", title="Stretch: closed-loop eigenvalues",
        size=(580, 540), legend=:topright)
    scatter!(p, real.(λ_closed), imag.(λ_closed); color=:crimson, markersize=3.5,
        marker=:diamond, label="closed loop  W + W_in W_out(lin)")
    plot!(p, cos.(θ), sin.(θ); color=:black, linestyle=:dash, label="unit circle")
    p
end

# ╔═╡ 219763c5-9682-4074-b915-72d53911c9b0
md"""
## X · Takeaways, questions, and what's still open

### Three lines to remember

1. **The state is a stack of stamped inputs.** Without the tanh, ``x_t = \sum_k W^k w\,u_{t-k}``.
2. **Eigenvalues set the fading.** ``\lvert\lambda\rvert`` is how fast each mode decays, ``\arg\lambda`` how fast it rotates, and ``\rho`` is the slowest mode.
3. **Memory is a budget of N.** Summed over all delays, a linear reservoir remembers exactly ``N`` inputs' worth. Nonlinearity, noise, and finite precision spend some of that budget before a readout can use it.

### Check yourself

1. If every ``W^k w`` pointed in the same direction, what would the total memory be, and why?
2. What happens to the memory curve if ``w`` is an eigenvector of ``W``?
3. Why does scaling ``w`` by 10 leave memory unchanged in the linear model, but not in the tanh reservoir?
4. Show that ``C`` satisfies ``C = W C W^{\top} + w w^{\top}``. What does that equation say about the state's covariance?
5. Give a counterexample to "a bigger spectral radius always means more memory."

### Open questions

- Why does ``\rho > 1`` sometimes work well in practice, and how does the answer depend on input strength?
- How much of this analysis carries over to learned linear recurrences like S4 and Mamba, where ``W`` is trained instead of frozen?
- In Part VIII, when do the formula and the probe disagree most, and what does that disagreement measure?

> **Don't train the dynamics. Train how to read the dynamics.** And now we know what there is to read.
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
LinearAlgebra = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
Printf = "de0858da-6303-5e67-8744-51eddeeeb8d7"
Random = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"

[compat]
Plots = "~1.41.7"
PlutoUI = "~0.7.84"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.13.0"
manifest_format = "2.1"
project_hash = "081d3ab64d7d32c84f29b261f5d086a09018cefe"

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
git-tree-sha1 = "0cfb779e24fdced77a05df1dbe99200821a9f563"
registries = "General"
uuid = "83423d85-b0ee-5818-9007-b63ccbeb887a"
version = "1.18.8+1"

[[deps.ColorSchemes]]
deps = ["ColorTypes", "ColorVectorSpace", "Colors", "FixedPointNumbers", "PrecompileTools", "Random"]
git-tree-sha1 = "060adaf7a5c2e14bca025edf0eea0206ffdebd87"
registries = "General"
uuid = "35d6a980-a343-548e-a6ea-1d62b119f2f4"
version = "3.32.0"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "af523e59de94de05b9b367a2ca4d63233aacd222"
registries = "General"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.5"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

[[deps.ColorVectorSpace]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Requires", "Statistics", "TensorCore"]
git-tree-sha1 = "96fce5c80e0834e96ab6d24fb384fd945c9cb2d4"
registries = "General"
uuid = "c3611d14-8923-5661-9e6a-0046d554d3a4"
version = "0.11.2"

    [deps.ColorVectorSpace.extensions]
    SpecialFunctionsExt = "SpecialFunctions"

    [deps.ColorVectorSpace.weakdeps]
    SpecialFunctions = "276daf66-3868-5448-9aa4-cd146d93841b"

[[deps.Colors]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Reexport"]
git-tree-sha1 = "0737a3e59f9d94957f5b177fa2ca40901636b85b"
registries = "General"
uuid = "5ae59095-9a9b-59fe-a467-6f913c188581"
version = "0.13.4"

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
git-tree-sha1 = "38ef52f18cbdfa783ec6c25acc23fb1e8525ec16"
registries = "General"
uuid = "ffbed154-4ef7-542d-bbb7-c09d3a79fcae"
version = "0.10.2"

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
git-tree-sha1 = "f2659a735f9360fedfa29925812380f322679e93"
registries = "General"
uuid = "2e619515-83b5-522b-bb60-26c02a35a201"
version = "2.10.0+0"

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
git-tree-sha1 = "e1e9ba3a8f5d71e6ae698f138a1362aeabb42e9f"
registries = "General"
uuid = "a3f928ae-7b40-5064-980b-68af3947d34b"
version = "2.18.3+0"

[[deps.Format]]
git-tree-sha1 = "9c68794ef81b08086aeb32eeaf33531668d5f5fc"
registries = "General"
uuid = "1fa38f19-a742-5d3f-a2b9-30dd87b9d5f8"
version = "1.3.7"

[[deps.FreeType2_jll]]
deps = ["Artifacts", "Bzip2_jll", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "d95a7a3a7e0f2fffc6291bd33035830aab01310b"
registries = "General"
uuid = "d7e528f0-a631-5988-bf34-fe36492bcfd7"
version = "2.15.0+0"

[[deps.FriBidi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e894be022a2eba58463939f1bf1f7f7006f27f52"
registries = "General"
uuid = "559328eb-81f9-559d-9380-de523a88c83c"
version = "1.0.19+0"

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
git-tree-sha1 = "ea9f1fb37ff10597353b56f3ba0ebd525acef6e0"
registries = "General"
uuid = "7746bdde-850d-59dc-9ae8-88ece973131d"
version = "2.90.1+0"

[[deps.Graphite2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "69ffb934a5c5b7e086a0b4fee3427db2556fba6e"
registries = "General"
uuid = "3b182d85-2403-5c21-9c21-1e1f0cc25472"
version = "1.3.16+0"

[[deps.HarfBuzz_jll]]
deps = ["Artifacts", "Cairo_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "Graphite2_jll", "JLLWrappers", "Libdl", "Libffi_jll"]
git-tree-sha1 = "f700c32c1e9e11b576592043f270e6b33868a56f"
registries = "General"
uuid = "2e76f6c2-a576-52d4-95c1-20adfe4de566"
version = "100.15000.0+0"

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
git-tree-sha1 = "d22e8bdb3f03c300a103ff23c0dd5a654c6701de"
registries = "General"
uuid = "92d709cd-6900-40b7-9082-c6be49f344b6"
version = "0.2.7"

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
git-tree-sha1 = "06d90f699285d055e34f0b014636a75a17ff2252"
registries = "General"
uuid = "682c06a0-de6a-54ab-a142-c8b1cf79cde6"
version = "1.13.4"

    [deps.JSON.extensions]
    JSONArrowExt = ["ArrowTypes"]
    JSONSerializationExt = ["Serialization"]

    [deps.JSON.weakdeps]
    ArrowTypes = "31f734f8-188a-4ce0-8406-c8a06bd891cd"
    Serialization = "9e88b42a-f829-5b0c-bbe9-9e923198166b"

[[deps.JpegTurbo_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e06b451acfb1c6fa5ea753b5042207226271f455"
registries = "General"
uuid = "aacddb02-875f-59d6-b918-886e6ef4fbf8"
version = "3.2.1+0"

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
git-tree-sha1 = "6d7c65411dda4bfa0beb7490476122b4f805cf31"
registries = "General"
uuid = "88015f11-f218-50d7-93a8-a6af411a945d"
version = "4.3.0+0"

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
git-tree-sha1 = "b8a91037379e1fd661e9b5ff3d7a770424b1f9f2"
registries = "General"
uuid = "4b2f31a3-9ecc-558c-b454-b3730dcb73e9"
version = "2.42.4+0"

[[deps.Libtiff_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "LERC_jll", "Libdl", "XZ_jll", "Zlib_jll", "Zstd_jll"]
git-tree-sha1 = "aebd334d06cee9f24cea70bd19a39749daf73881"
registries = "General"
uuid = "89763e89-9b03-5906-acba-b20f662cd828"
version = "4.7.3+0"

[[deps.Libuuid_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "9e887184f306b28dbfcff88cefbb0ec80f1aa9e0"
registries = "General"
uuid = "38a345b3-de98-5d2b-a5d3-14cd9215e700"
version = "2.42.4+0"

[[deps.LinearAlgebra]]
deps = ["Libdl", "OpenBLAS_jll", "libblastrampoline_jll"]
uuid = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
version = "1.13.0"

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
git-tree-sha1 = "d9d20d6eb2a3290ba5c70a1c013b45305cc39c9e"
registries = "General"
uuid = "e1d29d7a-bbdc-5cf2-9ac0-f12de2c33e28"
version = "1.2.1"

[[deps.Mmap]]
uuid = "a63ad114-7e13-5084-954f-fe012c677804"
version = "1.11.0"

[[deps.MozillaCACerts_jll]]
uuid = "14a3606d-f60d-562e-9121-12d972cd8159"
version = "2026.8.13"

[[deps.NaNMath]]
deps = ["OpenLibm_jll"]
git-tree-sha1 = "676c0f1c1c34224d6869675047a54b42fdc7b8c5"
registries = "General"
uuid = "77ba4419-2d1f-58cd-9bb1-8ffee604a2e3"
version = "1.1.5"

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
git-tree-sha1 = "b079a6affebde167dad8ffe0d670b53917fbcb68"
registries = "General"
uuid = "bac558e1-5e72-5ebc-8fee-abe8a469f55d"
version = "2.0.3"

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
git-tree-sha1 = "91503bbab255aec9374145accd1b09c7e108cd54"
registries = "General"
uuid = "69de0a69-1ddd-5017-9359-2bf0b02dc9f0"
version = "3.0.5"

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
git-tree-sha1 = "9869376035f47756b8b8e711fd0d06a06d51da6f"
registries = "General"
uuid = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
version = "0.7.84"

[[deps.PrecompileTools]]
deps = ["Preferences"]
git-tree-sha1 = "edbeefc7a4889f528644251bdb5fc9ab5348bc2c"
registries = "General"
uuid = "aea7be01-6a6a-4083-8856-8a6e6704d82a"
version = "1.3.4"

[[deps.Preferences]]
deps = ["TOML"]
git-tree-sha1 = "aef1987d90dcc2e2cbd919ad10b2d25bcce4f418"
registries = "General"
uuid = "21216c6a-2e73-6563-6e65-726566657250"
version = "1.6.1"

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
git-tree-sha1 = "b04bfab37484defe300b2f9ed64469abab2431ff"
registries = "General"
uuid = "ec057cc2-7a8d-4b58-b3b3-92acb9f63b42"
version = "2.12.0"

    [deps.StructUtils.extensions]
    StructUtilsDBInterfaceExt = ["DBInterface", "Tables"]
    StructUtilsDataFramesExt = ["DataFrames"]
    StructUtilsLazilyInitializedFieldsExt = ["LazilyInitializedFields"]
    StructUtilsMeasurementsExt = ["Measurements"]
    StructUtilsStaticArraysCoreExt = ["StaticArraysCore"]
    StructUtilsTablesExt = ["Tables"]

    [deps.StructUtils.weakdeps]
    DBInterface = "a10d1c49-ce27-4219-8d33-6db1a4562965"
    DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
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
deps = ["Serialization"]
git-tree-sha1 = "eb3b85ca904a1d1647b15acc091b113b8874b648"
registries = "General"
uuid = "5c2747f8-b7ea-4ff2-ba2e-563bfd36b1d4"
version = "1.7.3"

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
git-tree-sha1 = "ce91b54a5f90c4f27df6950706234b34e49cf79e"
registries = "General"
uuid = "4f6342f7-b3d2-589e-9d20-edeb45f2b2bc"
version = "1.8.14+0"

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
git-tree-sha1 = "704274ca960c42049fd9bda089fc4be32af5cdca"
registries = "General"
uuid = "a51aa0fd-4e3c-5386-b890-e753decda492"
version = "1.8.5+0"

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
git-tree-sha1 = "a54cf54677c9f6eac0d97e9d757c233b56bc21b9"
registries = "General"
uuid = "ea2f1a96-1ddc-540d-b46f-429655e07cfa"
version = "0.9.13+0"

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
git-tree-sha1 = "21e05cef1411bfe6b22a1ca8cbdc64a297d4b447"
registries = "General"
uuid = "a4ae2306-e953-59d6-aa16-d00cac43593b"
version = "3.15.3+0"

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
git-tree-sha1 = "21cbc8fc2ac0bb182ed461e556d9c062ae6a3164"
registries = "General"
uuid = "9a156e7d-b971-5f62-b2c9-67348b8fb97c"
version = "2.24.1+0"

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
# ╟─f38b2ffc-80a4-4f5a-91c9-bc701e7ea419
# ╟─f3f49249-dc28-4f90-a5ae-c7978306d03b
# ╟─e5121482-3929-4d22-a255-accb1a466884
# ╟─6bad6be2-8e7a-46e9-9f19-950499dd251d
# ╟─d7a7a3cc-8c3d-4f16-9293-de8fc88b2875
# ╟─7dabe929-c4a3-44bf-86cd-75e9bb049a79
# ╟─70eb9a0a-9626-4ae6-85e8-18fac0433cbd
# ╟─14aa4e71-9d3c-4dec-80a6-1f933d6c51e3
# ╟─1919e93a-d117-45ad-8988-93101c593af5
# ╟─e4163207-d094-4996-82f0-ee99731c9452
# ╟─5071950e-adec-4f11-bd83-6e77af67d461
# ╟─59001ac9-4063-49bc-a5b0-0a2d35d14880
# ╟─5b4c8012-ede7-4d0c-bfb8-8309fadb8908
# ╟─bef7e268-ffe9-46ab-a058-1ccace1d62e0
# ╟─b91dddd9-1389-4372-a341-738c837a7935
# ╟─89be9c1c-8eb5-440f-96f4-488157241955
# ╟─24114258-751b-4c83-89a0-47dc4ac87fc0
# ╟─b766ff10-b437-4db5-a511-49bbe060a724
# ╟─d9090b89-0655-4096-8f1a-8a1d93d20470
# ╟─7608d942-5d11-4a9d-9e6c-9992b5fb12e0
# ╟─e41686cd-6616-4227-9737-14726c167229
# ╟─de0279e1-7f9a-4098-8df0-5f2595f19a51
# ╟─cd73de00-81a0-4a05-ace9-da661dcf884c
# ╟─e01c683e-99a4-4df0-9de3-a361c0099eba
# ╟─864fa3f3-eab0-4e9b-a5ed-0de47db4304d
# ╟─90624fe3-6b82-46c9-982f-b0f1423674a6
# ╟─8350a73f-7aac-419f-bb75-9e0fed1d9d16
# ╟─93550840-067f-4cfc-8e1f-d3d9849acfb5
# ╟─d1711cbd-2106-419e-840d-31b5397a7623
# ╟─85f184e0-b464-4554-b675-299b0c83e786
# ╟─b7a1774f-1a42-421e-aba4-c70ee306f0c4
# ╟─2475263c-7854-4014-aded-c86a9f4fb02b
# ╟─d9814559-3a9a-4a39-a261-e34a7b6bc3c6
# ╟─66eebc57-8f4e-4b4f-8041-f5ee8bae8e66
# ╟─8c53765f-4ec0-4954-bf8b-2a6aab74fe57
# ╟─b2c55523-807c-4e30-a598-d0dbccbfd2ec
# ╟─66e61127-e26b-424a-8e0d-8d877a98b9ac
# ╟─d4f398ee-4b5c-4a95-b3d9-18086edd77d8
# ╟─265c28ea-0879-4955-825f-f87c44df8a13
# ╟─f5ee8c72-98e6-45b7-a1cd-7be8a7d83351
# ╟─ed4d19b8-85dc-4a68-8db5-4088754e64f4
# ╟─33288e16-ebe8-4fa9-9c24-c1ae7d510557
# ╟─7776c655-7c4e-4248-b151-5fff42969a50
# ╟─7f45b096-d380-4b73-8446-ab8c82e26123
# ╟─a9f5307c-8ece-48b0-af29-a9f1ced66b44
# ╟─4a41f8e4-d4d6-4278-889b-5123e842997d
# ╟─cfd8c364-eab4-4bd6-b528-ea79511070a7
# ╟─b76dc0c3-b078-42db-b03e-53cf192f09a9
# ╟─4242c225-83e2-465a-b654-0600c8fb4456
# ╟─2edc49c1-f71b-4135-ac06-43b173f29c6a
# ╟─ba5c875c-d7aa-4208-acff-b0f0f79edc82
# ╟─a60741f3-1075-45b0-b0ac-debe7aa95416
# ╟─5ec0c260-7f98-40a6-a73c-49ea44371ff3
# ╟─db4c9492-bf5f-45e2-b1d0-6d9c18bee074
# ╟─ea9e7ab5-730b-49dc-a577-c324694baad6
# ╟─7383d496-000e-45d0-9798-5d060397a31d
# ╟─d61b5e08-eea3-4d4e-8bed-5b6594a4d29c
# ╟─32e4034c-cb34-4cea-9c31-b9301543c8ef
# ╟─0b6ec6f3-9efe-4fda-9eed-fcfc3f724926
# ╟─44becdce-f4d4-45ec-8be4-0e7fc07991d4
# ╟─5b74c718-a2aa-416a-81f6-192bab215122
# ╟─aa220078-503d-486b-8150-4585279e6933
# ╟─ed1ba5c8-c4ff-464e-9304-3fca9543c6c3
# ╟─b093e3b4-7df2-4c58-9c56-dc87f32efa03
# ╟─8bb9c912-2286-4c53-b000-e394b870e4e1
# ╟─219763c5-9682-4074-b915-72d53911c9b0
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
