### A Pluto.jl notebook ###
# v0.20.13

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

# ╔═╡ 3c1b7a52-6d0e-4f6a-9b1d-2a8e5c7f4101
begin
    using PlutoUI, Plots, Distributions, Random, Statistics
    default(legendfontsize=9, titlefontsize=11, guidefontsize=10)
    TableOfContents(title="Going deeper", depth=2)
end

# ╔═╡ 56dbc99f-805a-4747-b86e-ca7df5923ecb
html"""
<div style="background: linear-gradient(135deg, #1d1446 0%, #4b2a8a 55%, #c2569b 100%);
            border-radius: 14px; padding: 30px 32px; color: white;">
  <div style="font-size: 13px; letter-spacing: 3px; opacity: 0.85;">18.C25 · FALL 2026 · LEXCEA KING &amp; YUSEF HOSEIN</div>
  <div style="font-size: 40px; font-weight: 800; margin: 8px 0;">✋ Is That My Hand? Part 2</div>
  <div style="font-size: 19px; opacity: 0.92;">From "how sure am I?" to "where do I point?"</div>
</div>
"""

# ╔═╡ 812a9975-163b-4b3d-a7ba-a796b6440d84
md"""
## 1. Recap: the missing step

From the main notebook (same model, same numbers): your real hand is at **0 cm**. The rubber hand is **``d``** cm away. Vision reports the rubber hand's position, proprioception reports the real hand's, and the brain computes

> **P(same hand)**: how sure it is that the seen hand and the felt hand are one hand.

But participants aren't asked *"how sure are you?"* They're asked **"point to your real hand."** To predict that, we need a second step: **given P(same hand), where does the brain say the hand is?**
"""

# ╔═╡ 6b473530-5cd7-46e1-a105-d209e1d1570e
html"""
<svg viewBox="0 0 760 200" width="100%" style="max-width:760px; font-family: sans-serif;">
  <defs><marker id="p2_arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M1 1L9 5L1 9z" fill="#d0d0d0"/></marker></defs>
  <rect x="10" y="40" width="200" height="40" rx="8" fill="#e6f1fb" stroke="#185fa5"/>
  <text x="110" y="65" text-anchor="middle" font-size="14" font-weight="700" fill="#0c447c">What I see</text>
  <rect x="10" y="92" width="200" height="40" rx="8" fill="#faeeda" stroke="#854f0b"/>
  <text x="110" y="117" text-anchor="middle" font-size="14" font-weight="700" fill="#633806">What I feel</text>
  <line x1="212" y1="86" x2="262" y2="86" stroke="#d0d0d0" stroke-width="2" marker-end="url(#p2_arrow)"/>
  <rect x="266" y="46" width="220" height="80" rx="10" fill="#eeedfe" stroke="#534ab7"/>
  <text x="376" y="74" text-anchor="middle" font-size="14" font-weight="700" fill="#3c3489">Step 1: how sure am I</text>
  <text x="376" y="93" text-anchor="middle" font-size="14" font-weight="700" fill="#3c3489">it's one hand?</text>
  <text x="376" y="114" text-anchor="middle" font-size="13" fill="#534ab7">P(same hand)</text>
  <line x1="488" y1="86" x2="532" y2="86" stroke="#d0d0d0" stroke-width="2" marker-end="url(#p2_arrow)"/>
  <rect x="536" y="46" width="214" height="80" rx="10" fill="#faece7" stroke="#d85a30" stroke-width="2.5"/>
  <text x="643" y="74" text-anchor="middle" font-size="14" font-weight="700" fill="#712b13">Step 2: where do I</text>
  <text x="643" y="93" text-anchor="middle" font-size="14" font-weight="700" fill="#712b13">point?</text>
  <text x="643" y="114" text-anchor="middle" font-size="13" fill="#993c1d">the drift</text>
  <text x="376" y="160" text-anchor="middle" font-size="13" fill="#888780">last presentation</text>
  <text x="643" y="160" text-anchor="middle" font-size="13" font-weight="700" fill="#888780">today (new)</text>
</svg>
"""

# ╔═╡ 19990fe2-d875-46de-a0e4-b16097e240db
md"""
There are two candidate answers:

- **If it's one hand:** merge the reports (Act 1's trust-weighted average, now with a weak prior). Call this the **fused estimate**. With sharp vision, it sits almost on the rubber hand.
- **If it's two hands:** ignore vision and rely on proprioception alone. Call this the **alone estimate**. Here it sits at the real hand, 0 cm.

**Move the rubber hand and watch both answers:** $(@bind d1 Slider(5:1:50, default=15, show_value=true)) cm away

*(The error bars and starting expectation come from the sliders in Section 2.)*
"""

# ╔═╡ 7a4f6c83-1b2d-4e95-a0c7-93d5e8b21f03
begin
    # ---- Same model as the main notebook (Körding et al., 2007) ----------------
    μ0_prior = 0.0     # cm: prior centre for hand positions
    σ0_prior = 30.0    # cm: prior spread

    # log P(x_v, x_s | one cause), true position integrated out
    function log_like_common(xv, xs, σv, σs; μ0=μ0_prior, σ0=σ0_prior)
        V = σv^2 * σs^2 + σv^2 * σ0^2 + σs^2 * σ0^2
        Q = (xv - xs)^2 * σ0^2 + (xv - μ0)^2 * σs^2 + (xs - μ0)^2 * σv^2
        return -Q / (2V) - log(2π) - 0.5 * log(V)
    end

    # log P(x_v, x_s | two separate causes)
    log_like_separate(xv, xs, σv, σs; μ0=μ0_prior, σ0=σ0_prior) =
        logpdf(Normal(μ0, sqrt(σv^2 + σ0^2)), xv) + logpdf(Normal(μ0, sqrt(σs^2 + σ0^2)), xs)

    # Bayes' rule: P(one cause | data), computed with logs to avoid underflow
    function p_common(xv, xs, σv, σs, prior; kw...)
        a = log_like_common(xv, xs, σv, σs; kw...) + log(prior)
        b = log_like_separate(xv, xs, σv, σs; kw...) + log(1 - prior)
        return 1 / (1 + exp(b - a))
    end

    # Best guess for the felt hand if it IS one hand (merge vision + touch + weak prior)
    fused_estimate(xv, xs, σv, σs; μ0=μ0_prior, σ0=σ0_prior) =
        (xv / σv^2 + xs / σs^2 + μ0 / σ0^2) / (1 / σv^2 + 1 / σs^2 + 1 / σ0^2)

    # Best guess for the felt hand if the seen hand is a different thing (touch + weak prior only)
    alone_estimate(xs, σs; μ0=μ0_prior, σ0=σ0_prior) =
        (xs / σs^2 + μ0 / σ0^2) / (1 / σs^2 + 1 / σ0^2)

    # ---- NEW: what does the brain report, given its belief? -------------------
    # Real hand at 0 cm (proprioception reports xs = 0); rubber hand at d cm (vision reports xv = d).
    function drift_models(d, σv, σs, prior)
        p = p_common(d, 0.0, σv, σs, prior)       # step 1: belief in "one hand"
        f = fused_estimate(d, 0.0, σv, σs)        # answer if one hand
        a = alone_estimate(0.0, σs)               # answer if two hands
        return (P = p, fused = f, alone = a,
                averaging = p * f + (1 - p) * a,  # blend by belief
                selection = p > 0.5 ? f : a)      # commit to the likelier story
    end
end

# ╔═╡ 9b2d8e45-3c6f-4a17-b8e0-4f7a1c5d6204
md"""
## 2. From belief to drift

Blend the two answers, weighting each by how likely its explanation is:

```math
\text{predicted drift} \;=\; P(\text{same hand}) \times \text{fused} \;+\; \bigl(1 - P(\text{same hand})\bigr) \times \text{alone}
```

| Control | | Meaning |
|:--|:--|:--|
| Vision error bar ``\sigma_v`` (cm) | $(@bind σv3 Slider(0.5:0.5:6, default=2, show_value=true)) | how sharp the seen hand is |
| Hidden-hand error bar ``\sigma_s`` (cm) | $(@bind σs3 Slider(1:1:20, default=10, show_value=true)) | how vague the hidden hand is |
| Starting expectation | $(@bind prior3 Slider(0.05:0.05:0.95, default=0.8, show_value=true)) | how likely "same hand" seemed before comparing signals (in-sync brushing → high) |
"""

# ╔═╡ b3e34394-df9d-4efe-a059-80464a50cf8d
rec1 = drift_models(Float64(d1), σv3, σs3, prior3);

# ╔═╡ 8a6fe722-61a7-4359-87bc-8df7f86efef6
let
    p = plot(xlims=(-5, 55), ylims=(-1.3, 1.7), yticks=false, grid=false, legend=false,
        xlabel="position along the table (cm)", size=(800, 260))
    plot!(p, Shape([-5, 55, 55, -5], [-0.25, -0.25, 0.25, 0.25]),
        c=RGB(0.96, 0.93, 0.88), lc=RGB(0.66, 0.61, 0.53))
    scatter!(p, [0.0], [0.0], m=(:circle, 11, :black))
    scatter!(p, [Float64(d1)], [0.0], m=(:circle, 11, :crimson))
    scatter!(p, [rec1.fused], [0.9], m=(:diamond, 11, :teal))
    scatter!(p, [rec1.alone], [0.9], m=(:rect, 10, :gray))
    annotate!(p, 0, -0.8, text("real hand", 9, :black))
    annotate!(p, Float64(d1), -0.8, text("rubber hand", 9, :crimson))
    annotate!(p, rec1.fused, 1.4, text("one-hand answer", 9, :teal))
    annotate!(p, rec1.alone, 1.4, text("two-hand answer", 9, :gray))
    p
end

# ╔═╡ e8e33005-c322-45d4-a032-01c9a6f55035
md"""
At **$(d1) cm**: if it's one hand, the brain would point at **$(round(rec1.fused, digits=1)) cm**, almost on the rubber hand. If it's two hands, it would point at **$(round(rec1.alone, digits=1)) cm**, the real hand. And it is **$(round(Int, 100 * rec1.P))%** sure it's one hand.

"""

# ╔═╡ da85d155-61d5-4404-a7d7-ffeedc2c49c8
let
    P = round(rec1.P, digits=2)
    Q = round(1 - rec1.P, digits=2)
    f = round(rec1.fused, digits=1)
    a = round(rec1.alone, digits=1)
    drift = round(rec1.averaging, digits=1)
    Markdown.parse("""
**Worked example at $(d1) cm** (the distance from Section 1):

P × fused + (1 − P) × alone = $(P) × $(f) + $(Q) × $(a) = **$(drift) cm** of drift toward the rubber hand.

Same idea as *"70% sure → move 70% of the way."* The red dot on the graph below marks this distance.
""")
end

# ╔═╡ b1c7f3a6-5e8d-4290-9a34-d2e6b0f87305
begin
    dr3 = 0:0.5:60
    res3 = [drift_models(Float64(d), σv3, σs3, prior3) for d in dr3]
    p_same3 = [r.P for r in res3]
    fused3 = [r.fused for r in res3]
    avg3 = [r.averaging for r in res3]
    sel3 = [r.selection for r in res3]
    ipk3 = argmax(avg3)
end;

# ╔═╡ c4e9a2d7-7f1b-4b63-8c15-e0a3d95b4a06
let
    p1 = plot(dr3, p_same3, lw=3, c=:purple, legend=false, ylims=(0, 1.02), xlims=(0, 60),
        ylabel="P(same hand)", title="Step 1 · how sure is the brain it's one hand?")
    hline!(p1, [0.5], ls=:dot, c=:gray)

    p2 = plot(dr3, fused3, lw=2, ls=:dash, c=:teal, label="always merge (fused estimate)")
    plot!(p2, dr3, sel3, lw=2, ls=:dot, c=:gray, label="selection (all-or-nothing)")
    plot!(p2, dr3, avg3, lw=3.5, c=:purple, label="averaging (blend by P)")
    scatter!(p2, [dr3[ipk3]], [avg3[ipk3]], m=(:star5, 12, :purple), label="")
    scatter!(p2, [Float64(d1)], [rec1.averaging], m=(:circle, 9, :crimson), label="")
    vline!(p2, [30], ls=:dashdot, c=:black, label="")
    annotate!(p2, 31, 0.4 * maximum(fused3), text("Lloyd (2007): illusion weak beyond ~30 cm", 8, :black, :left))
    plot!(p2, xlims=(0, 60), xlabel="distance between real and rubber hand (cm)",
        ylabel="predicted drift (cm)", legend=:topleft,
        title="Step 2 · where the brain says the real hand is")

    plot(p1, p2, layout=grid(2, 1, heights=[0.35, 0.65]), size=(800, 560))
end

# ╔═╡ d8f3b5e9-9a2c-4d71-a6b8-17c4e2f09307
md"""
With your settings, predicted drift **peaks at $(round(avg3[ipk3], digits=1)) cm** when the rubber hand is **$(dr3[ipk3]) cm** away, then falls back toward zero.

### What should you notice?

- **A hump, not a line.** A brain that *always* merges (teal) would be pulled further and further as the rubber hand moves away. The "same hand?" step is what makes the pull collapse at large distances, in the spirit of the falloff reported by Lloyd (2007).
- **The rise:** while P(same hand) stays high, drift tracks the fused estimate, which grows with ``d``.
- **The fall:** once the gap is too big to blame on noise, P(same hand) collapses and the brain falls back on proprioception alone.
- **Selection (gray)** is the all-or-nothing version of the same idea: a cliff instead of a slope.
- **Try it:** shrink ``\sigma_s`` and the peak moves left and shrinks. Drop the starting expectation and the brain gives up sooner.
"""

# ╔═╡ a832bbb4-605b-4576-b3de-62d07e30f844
md"""
### Why a hump? Two forces multiply

Because the two-hand answer is 0 cm, the drift is just **P(same hand) × the one-hand answer**. As the rubber hand moves away:

- the **one-hand answer grows** (more pull), and
- **P(same hand) shrinks** (less belief).

Multiply a rising line by a falling one and you get a hump.
"""

# ╔═╡ 32091e1a-d113-45c6-b3da-6fb7bbd0b0d0
let
    p = plot(dr3, fused3, lw=2.5, ls=:dash, c=:teal, label="one-hand answer (grows)",
        ylims=(0, 60), xlims=(0, 60), ylabel="cm", xlabel="distance between real and rubber hand (cm)",
        legend=:topleft, size=(800, 400), right_margin=12Plots.mm,
        title="More pull × less belief = a hump")
    plot!(p, dr3, avg3, lw=3.5, c=:purple, label="drift = P × one-hand answer")
    plot!(twinx(p), dr3, p_same3, lw=2.5, ls=:dot, c=:gray, ylims=(0, 1.0), xlims=(0, 60),
        ylabel="P(same hand)", label="P(same hand) (shrinks), right axis", legend=:topright)
end

# ╔═╡ 6dca85d2-b1d5-495c-85a8-73d7a1bca1c5
let
    rows = ["| Rubber hand distance | P(same hand) | One-hand answer | Drift (P × one-hand) |",
            "|:--:|:--:|:--:|:--:|"]
    for d in (5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 40.0)
        r = drift_models(d, σv3, σs3, prior3)
        push!(rows, "| $(Int(d)) cm | $(round(Int, 100 * r.P))% | $(round(r.fused, digits=1)) cm | **$(round(r.averaging, digits=1)) cm** |")
    end
    Markdown.parse(join(rows, "\n"))
end

# ╔═╡ 6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b0a
html"""
<div style="background: linear-gradient(135deg, #1d1446 0%, #4b2a8a 55%, #c2569b 100%);
            border-radius: 12px; padding: 16px 24px; color: white; margin-top: 18px;">
  <div style="font-size: 12px; letter-spacing: 3px; opacity: 0.85;">SECTION 3</div>
  <div style="font-size: 26px; font-weight: 800; margin: 2px 0;">Same average, different brain</div>
  <div style="font-size: 16px; opacity: 0.92;">Three ways to turn a belief into an answer</div>
</div>
"""

# ╔═╡ e2a6c1f8-b4d3-4f08-9e57-8a1d6b3c5008
md"""
## 3. Same average, different brain

"Blend by P" is only one rule for turning a belief into an answer. Scientists have proposed three, and tested them on real people. The surprise: **averaging and probability matching predict the same *average* drift** (the weighted coin flip averages out to the blend). What differs is the **shape of the single-trial answers**.
"""

# ╔═╡ 6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b01
html"""
<style>
  .p2grid { display:grid; grid-template-columns: repeat(3, 1fr); gap:14px; margin: 8px 0; }
  @media (max-width: 800px) { .p2grid { grid-template-columns: 1fr; } }
  .p2card { border-radius: 12px; padding: 14px 16px; border: 1.5px solid; font-family: sans-serif; }
  .p2eyebrow { font-size: 12px; letter-spacing: 2px; font-weight: 700; }
  .p2name { font-size: 20px; font-weight: 800; margin: 2px 0 8px; }
  .p2rule { font-size: 15px; font-weight: 600; border-radius: 8px; padding: 8px 10px; margin-bottom: 10px; background: rgba(255,255,255,0.65); }
  .p2body { font-size: 14px; line-height: 1.45; }
</style>
<div class="p2grid">
  <div class="p2card" style="background:#eeedfe; border-color:#534ab7; color:#26215c;">
    <div class="p2eyebrow" style="color:#534ab7;">MODEL AVERAGING</div>
    <div class="p2name" style="color:#3c3489;">Blend both stories</div>
    <div class="p2rule">Always report P × fused + (1 − P) × alone. One compromise answer.</div>
    <div class="p2body"><b>Where it comes from:</b> the standard rule for being as close as possible on average (minimizing squared error). It is the rule in Körding et al.'s (2007) causal inference model.</div>
    <div class="p2body" style="margin-top:8px;"><b>Evidence:</b> In Wozny et al. (2010), 18 of 110 people (16%) were best fit by averaging.</div>
  </div>
  <div class="p2card" style="background:#f1efe8; border-color:#888780; color:#2c2c2a;">
    <div class="p2eyebrow" style="color:#5f5e5a;">MODEL SELECTION</div>
    <div class="p2name" style="color:#444441;">Commit, then act as if certain</div>
    <div class="p2rule">Report <i>fused</i> if P &gt; 50%, otherwise <i>alone</i>. Always the likelier story.</div>
    <div class="p2body"><b>Where it comes from:</b> mostly theory. In Stocker &amp; Simoncelli's "conditioned perception" the brain first commits to one explanation, then later estimates use only that one. Wozny et al. also point to earlier ideas by Yuille &amp; Bülthoff.</div>
    <div class="p2body" style="margin-top:8px;"><b>Evidence:</b> the rarest in the one study that compared all three: 10 of 110 people (9%).</div>
  </div>
  <div class="p2card" style="background:#faece7; border-color:#d85a30; color:#4a1b0c;">
    <div class="p2eyebrow" style="color:#993c1d;">PROBABILITY MATCHING</div>
    <div class="p2name" style="color:#712b13;">A weighted coin flip</div>
    <div class="p2rule">Report <i>fused</i> with probability P, otherwise <i>alone</i>. Different answers to the identical stimulus.</div>
    <div class="p2body"><b>Where it comes from:</b> decision-making research, where people often choose options in proportion to their probabilities, and "sampling" ideas in which the brain draws one explanation at random from its beliefs.</div>
    <div class="p2body" style="margin-top:8px;"><b>Evidence:</b> the most common: 82 of 110 people (75%) in Wozny et al. (2010).</div>
  </div>
</div>
<p style="font-size:13px; color:#888780; margin-top:4px;"><i>All of this evidence comes from sights and sounds, not from the rubber hand.</i></p>
"""

# ╔═╡ f5b8d3a1-c6e4-4a92-b0f3-25e7c9a1d609
md"""
### Try it: what do the strategies do at the 50% point?

Section 2's sliders are above; **these are Section 3's own**, so this part stands on its own. Next we find the distance where P(same hand) is **exactly 50%**, then simulate single trials *at* that distance, and on either side of it.

| Control | | Meaning |
|:--|:--|:--|
| Vision error bar ``\sigma_v`` (cm) | $(@bind σv4 Slider(0.5:0.5:6, default=2, show_value=true)) | how sharp the seen hand is |
| Hidden-hand error bar ``\sigma_s`` (cm) | $(@bind σs4 Slider(1:1:20, default=10, show_value=true)) | how vague the hidden hand is |
| Starting expectation | $(@bind prior4 Slider(0.5:0.05:0.95, default=0.8, show_value=true)) | how likely "same hand" seemed before comparing signals (in-sync brushing → high) |

!!! tip "Predict first"
    Near the distance where P(same hand) is about 50%, what will single-trial answers look like under averaging? Under probability matching?
"""

# ╔═╡ 6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b05
begin
    # ---- Where is P(same hand) = 50%? -------------------------------------------------
    # Setup: real hand at 0 cm (the centre of the prior), touch reports 0, rubber hand seen at d.
    # For this setup  ln(evidence ratio) = A - d²/(2τ²),  the closed form of
    # log_like_common - log_like_separate from the model above.
    function evidence_terms(σv, σs; σ0=σ0_prior)
        V = σv^2 * σs^2 + σv^2 * σ0^2 + σs^2 * σ0^2
        A = 0.5 * log(1 + σ0^4 / V)             # "Occam factor": ln(evidence ratio) at zero gap
        τ = sqrt(V * (σv^2 + σ0^2) / σ0^4)      # how fast the evidence collapses as the gap grows
        return (A = A, τ = τ)
    end

    log_odds(prior) = log(prior / (1 - prior))

    # the gap d* where posterior odds = 1, i.e. P(same hand) = 50%
    function crossover_distance(σv, σs, prior)
        A, τ = evidence_terms(σv, σs)
        return τ * sqrt(max(0.0, 2 * (A + log_odds(prior))))
    end

    # simulate noisy trials at distance d under the three strategies
    function simulate_trials(d, σv, σs, prior; n=5_000, seed=11)
        rng = MersenneTwister(seed)
        xv = d .+ σv .* randn(rng, n)           # noisy vision of the rubber hand
        xs = σs .* randn(rng, n)                # noisy proprioception of the real hand (at 0)
        P = p_common.(xv, xs, σv, σs, prior)    # belief in "one hand", trial by trial
        F = fused_estimate.(xv, xs, σv, σs)     # answer if one hand
        A = alone_estimate.(xs, σs)             # answer if two hands
        return (avg = P .* F .+ (1 .- P) .* A,                 # averaging
                sel = ifelse.(P .> 0.5, F, A),                 # selection
                mat = ifelse.(rand(rng, n) .< P, F, A),        # probability matching
                Pbar = mean(P))
    end

    # share of answers "in the middle": 25% to 75% of the way from the real to the rubber hand
    mid_share(x, d) = mean((x .> 0.25d) .& (x .< 0.75d))
    fmt1(x) = round(x, digits=1)
    pct(x) = round(Int, 100x)
end

# ╔═╡ 6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b06
begin
    s4 = sqrt(σv4^2 + σs4^2)                      # typical size of a gap caused by noise alone
    odds4 = prior4 / (1 - prior4)
    dstar4 = crossover_distance(σv4, σs4, prior4)
    d_list4 = [0.5, 1.0, 1.5] .* dstar4           # closer, at the 50% point, farther

    # the chain of calculation, using the notebook's own likelihood functions
    function evidence_chain(d)
        BF = exp(log_like_common(d, 0.0, σv4, σs4) - log_like_separate(d, 0.0, σv4, σs4))
        post = BF * odds4
        return (d = d, z = d / s4, BF = BF, post = post, P = post / (1 + post))
    end
    chain4 = evidence_chain.(d_list4)
end;

# ╔═╡ 6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b07
let
    row(num, name, defn, f) = """
      <tr>
        <td style="padding:8px 10px; vertical-align:top;"><b>$(num). $(name)</b><div style="font-size:13px; opacity:0.75;">$(defn)</div></td>
        <td style="padding:8px 10px; text-align:center; font-size:17px;">$(f(1))</td>
        <td style="padding:8px 10px; text-align:center; font-size:19px; font-weight:800; background:#faece7; color:#712b13; border-left:2px solid #d85a30; border-right:2px solid #d85a30;">$(f(2))</td>
        <td style="padding:8px 10px; text-align:center; font-size:17px;">$(f(3))</td>
      </tr>"""
    rows = join([
        row(1, "Gap d (cm)", "where vision says the hand is, minus where touch says", i -> fmt1(chain4[i].d)),
        row(2, "Gap in typical errors, d/s", "the gap divided by s, the size of gap noise alone would cause", i -> round(chain4[i].z, digits=2)),
        row(3, "Evidence ratio", "how many times better 'one hand' explains the gap than 'two things' does", i -> round(chain4[i].BF, sigdigits=3)),
        row(4, "Prior odds", "the starting expectation as odds, π / (1 − π)", i -> round(odds4, digits=2)),
        row(5, "Posterior odds", "evidence ratio × prior odds", i -> round(chain4[i].post, sigdigits=3)),
        row(6, "P(same hand)", "posterior odds ÷ (1 + posterior odds)", i -> round(chain4[i].P, digits=3)),
    ])
    HTML("""
    <div style="font-family:sans-serif; margin:10px 0;">
      <div style="font-size:22px; font-weight:800; margin-bottom:2px;">The math behind the sliders</div>
      <div style="font-size:15px; opacity:0.85; margin-bottom:8px;">Move the sliders and watch each step change. The middle column is the distance where P(same hand) is exactly 50%.</div>
      <table style="border-collapse:collapse; width:100%; font-size:15px;">
        <thead><tr style="background:#eeedfe; color:#3c3489;">
          <th style="padding:8px 10px; text-align:left;">Step</th>
          <th style="padding:8px 10px;">Closer</th>
          <th style="padding:8px 10px; background:#d85a30; color:white;">At the 50% point</th>
          <th style="padding:8px 10px;">Farther</th></tr></thead>
        <tbody>$(rows)</tbody>
      </table>
      <div style="font-size:14px; margin-top:8px; opacity:0.85;">With your sliders, <b>s = $(fmt1(s4)) cm</b> and the 50% point is <b>d* = $(fmt1(dstar4)) cm</b>, where the posterior odds equal 1.</div>
    </div>
    """)
end

# ╔═╡ 0a7c4e92-d8f5-4b1a-8c63-b9e2f4d7160a
begin
    sims4 = [simulate_trials(d, σv4, σs4, prior4) for d in d_list4]
end;

# ╔═╡ 1d9f6b35-e0a7-4c2d-9f81-c3a5e7b8240b
let
    strat = [(:avg, "Averaging", :purple), (:sel, "Selection", :gray), (:mat, "Probability matching", RGB(0.85, 0.35, 0.19))]
    titles = ["Closer: d = ", "At the 50% point: d* = ", "Farther: d = "]
    allr = reduce(vcat, [getfield(s, k) for s in sims4 for k in (:avg, :sel, :mat)])
    xlo, xhi = quantile(allr, [0.003, 0.997])
    bins = range(floor(xlo), ceil(xhi), length=61)

    panels = []
    for (j, (key, name, col)) in enumerate(strat)
        for (i, s) in enumerate(sims4)
            x = getfield(s, key)
            ttl = j == 1 ? titles[i] * string(fmt1(d_list4[i])) * " cm" : ""
            p = histogram(x, bins=bins, normalize=:probability, c=col, lc=col, alpha=0.75,
                legend=false, title=ttl, ylabel=(i == 1 ? name : ""),
                xlabel=(j == 3 ? "reported hand position (cm)" : ""), xlims=(first(bins), last(bins)))
            vline!(p, [0.0], c=:black, ls=:dash, lw=1.5)
            vline!(p, [d_list4[i]], c=:crimson, ls=:dash, lw=1.5)
            vline!(p, [mean(x)], c=:black, lw=2.5)
            push!(panels, p)
        end
    end
    plot(panels..., layout=(3, 3), size=(950, 680))
end

# ╔═╡ 2e0a7c46-f1b8-4d3e-a092-d4b6f8c9350c
md"""
*Dashed black = real hand, dashed red = rubber hand, solid black = mean of that panel.*

| Distance | Average P across trials | Mean drift (cm): averaging / selection / matching | Answers "in the middle": averaging / selection / matching |
|:--|:--:|:--:|:--:|
| Closer, $(fmt1(d_list4[1])) cm | $(round(sims4[1].Pbar, digits=2)) | $(fmt1(mean(sims4[1].avg))) / $(fmt1(mean(sims4[1].sel))) / $(fmt1(mean(sims4[1].mat))) | $(pct(mid_share(sims4[1].avg, d_list4[1])))% / $(pct(mid_share(sims4[1].sel, d_list4[1])))% / $(pct(mid_share(sims4[1].mat, d_list4[1])))% |
| **At the 50% point, $(fmt1(d_list4[2])) cm** | **$(round(sims4[2].Pbar, digits=2))** | $(fmt1(mean(sims4[2].avg))) / $(fmt1(mean(sims4[2].sel))) / $(fmt1(mean(sims4[2].mat))) | $(pct(mid_share(sims4[2].avg, d_list4[2])))% / $(pct(mid_share(sims4[2].sel, d_list4[2])))% / $(pct(mid_share(sims4[2].mat, d_list4[2])))% |
| Farther, $(fmt1(d_list4[3])) cm | $(round(sims4[3].Pbar, digits=2)) | $(fmt1(mean(sims4[3].avg))) / $(fmt1(mean(sims4[3].sel))) / $(fmt1(mean(sims4[3].mat))) | $(pct(mid_share(sims4[3].avg, d_list4[3])))% / $(pct(mid_share(sims4[3].sel, d_list4[3])))% / $(pct(mid_share(sims4[3].mat, d_list4[3])))% |

"In the middle" means between 25% and 75% of the way from the real hand to the rubber hand.

### What should you notice?

- **Same mean, different shape.** In every column, averaging and matching have almost the same mean (small differences are just random sampling in 5,000 trials). But averaging fills the middle with compromise answers, while matching splits between *near the rubber hand* and *near the real hand*.
- **The contrast tends to be sharpest at the 50% point** (middle column), where the coin is fairest. The average P across trials is close to 50% but not exactly, because noisy readings push P above and below ½ from trial to trial.
- **Closer:** most trials say "one hand," so answers cluster near the rubber hand. **Farther:** most trials say "two hands," so answers cluster near the real hand.
- **Selection also looks two-humped here.** Its split comes from noise pushing P above or below ½, not from a coin flip. Telling selection from matching is subtler, which is why Wozny et al. fit each person's whole set of 525 responses instead of eyeballing one histogram.
- **So the evidence is in the distribution**, not the mean. That is how Wozny et al. (2010) separated the strategies.

*The noise levels are illustrative, as in the main notebook. The shapes are the point, not the exact numbers.*
"""

# ╔═╡ 7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c05
begin
    # Scan a grid of settings: which ones hit BOTH real numbers?
    scan_grid5 = 0.5:0.5:15
    scan_priors5 = [0.5, 0.7, 0.8, 0.9, 0.95]
    scan5 = [(σv = a, σs = b, prior = q,
              drift15 = drift_models(15.0, a, b, q).averaging,
              dstar = crossover_distance(a, b, q))
             for a in scan_grid5, b in scan_grid5, q in scan_priors5]
    fits5 = [r for r in vec(scan5) if 1.6 <= r.drift15 <= 2.8 && 25 <= r.dstar <= 35]
    ratio5 = isempty(fits5) ? (NaN, NaN) : extrema([r.σv / r.σs for r in fits5])
end;

# ╔═╡ 7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c09
md"""
### Questions to leave the class with

- If most people really do probability matching, is that a flaw? Wozny et al. note it could pay off in a changing world where it helps to keep exploring both explanations.
- Where does the **starting expectation** come from? We called it a prior (in-sync brushing → high). Chancel et al. (2022) treated *timing* as evidence in exactly this way.
- If you could run **one new experiment** to pin down this model, what would you measure?
"""

# ╔═╡ 7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c0a
html"""
<div style="border-radius:12px; padding:16px 22px; background: linear-gradient(135deg, #1d1446 0%, #4b2a8a 55%, #c2569b 100%); color:white; font-family:sans-serif; margin:12px 0;">
  <div style="font-size:12px; letter-spacing:3px; opacity:0.85;">TAKEAWAY</div>
  <div style="font-size:18px; line-height:1.45; margin-top:4px;">deciding <i>"one cause or two?"</i> is not the end of the story. What the brain <b>does with that belief</b> (average, select or match) is a separate question, and each leaves a different fingerprint in the data. Telling them apart takes many trials and independent measurements of the noise, not just a curve that looks right.</div>
</div>
"""

# ╔═╡ 40c2e9a8-13da-4f50-82b4-f6d8b0e1572e
md"""
### References

*Same simplifications as the main notebook: one-dimensional positions, Gaussian noise, illustrative noise levels.*

- Chancel, M., Ehrsson, H. H. & Ma, W. J. (2022). Uncertainty-based inference of a common cause for body ownership. *eLife*, 11, e77221.
- Folegatti, A., de Vignemont, F., Pavani, F., Rossetti, Y. & Farnè, A. (2009). Losing one's hand: visual-proprioceptive conflict affects touch perception. *PLoS ONE*, 4(9), e6920.
- Körding, K. P. et al. (2007). Causal inference in multisensory perception. *PLoS ONE*, 2(9), e943.
- Lloyd, D. M. (2007). Spatial limits on referred touch to an alien limb may reflect boundaries of visuo-tactile peripersonal space surrounding the hand. *Brain and Cognition*, 64, 104–109.
- Stocker, A. A. & Simoncelli, E. P. (2008). A Bayesian model of conditioned perception. *Advances in Neural Information Processing Systems 20* (NIPS 2007).
- Wozny, D. R., Beierholm, U. R. & Shams, L. (2010). Probability matching as a computational strategy used in perception. *PLoS Computational Biology*, 6, e1000871.

*Selection's theory sources (Yuille & Bülthoff, 1996; Yuille & Clark, 1993) are as cited by Wozny et al. (2010).*
"""

# ╔═╡ 00000000-0000-0000-0000-000000000001
PLUTO_PROJECT_TOML_CONTENTS = """
[deps]
Distributions = "31c24e10-a181-5473-b8eb-7969acd0382f"
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
PlutoUI = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
Random = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"

[compat]
Distributions = "~0.25.131"
Plots = "~1.41.7"
PlutoUI = "~0.7.83"
"""

# ╔═╡ 00000000-0000-0000-0000-000000000002
PLUTO_MANIFEST_TOML_CONTENTS = """
# This file is machine-generated - editing it directly is not advised

julia_version = "1.11.3"
manifest_format = "2.0"
project_hash = "925b57bde6244ea57a2f5214c863fab508703de9"

[[deps.AbstractPlutoDingetjes]]
git-tree-sha1 = "e71ee7b4aa06b045259a7d6101e1cb45ad140bce"
uuid = "6e696c72-6542-2067-7265-42206c756150"
version = "1.4.1"

[[deps.Accessors]]
deps = ["CompositionsBase", "ConstructionBase", "Dates", "InverseFunctions", "MacroTools"]
git-tree-sha1 = "7063ad1083578215c7c4bf410368150abe8d5524"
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

[[deps.AliasTables]]
deps = ["PtrArrays", "Random"]
git-tree-sha1 = "9876e1e164b144ca45e9e3198d0b689cadfed9ff"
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
uuid = "6e34b625-4abd-537c-b88f-471c36dfa7a0"
version = "1.0.9+0"

[[deps.Cairo_jll]]
deps = ["Artifacts", "Bzip2_jll", "CompilerSupportLibraries_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "JLLWrappers", "Libdl", "Pixman_jll", "Xorg_libXext_jll", "Xorg_libXrender_jll", "Zlib_jll", "libpng_jll"]
git-tree-sha1 = "1fa950ebc3e37eccd51c6a8fe1f92f7d86263522"
uuid = "83423d85-b0ee-5818-9007-b63ccbeb887a"
version = "1.18.7+0"

[[deps.ColorSchemes]]
deps = ["ColorTypes", "ColorVectorSpace", "Colors", "FixedPointNumbers", "PrecompileTools", "Random"]
git-tree-sha1 = "b0fd3f56fa442f81e0a47815c92245acfaaa4e34"
uuid = "35d6a980-a343-548e-a6ea-1d62b119f2f4"
version = "3.31.0"

[[deps.ColorTypes]]
deps = ["FixedPointNumbers", "Random"]
git-tree-sha1 = "67e11ee83a43eb71ddc950302c53bf33f0690dfe"
uuid = "3da002f7-5984-5a60-b8a6-cbb66c0b333f"
version = "0.12.1"
weakdeps = ["StyledStrings"]

    [deps.ColorTypes.extensions]
    StyledStringsExt = "StyledStrings"

[[deps.ColorVectorSpace]]
deps = ["ColorTypes", "FixedPointNumbers", "LinearAlgebra", "Requires", "Statistics", "TensorCore"]
git-tree-sha1 = "8b3b6f87ce8f65a2b4f857528fd8d70086cd72b1"
uuid = "c3611d14-8923-5661-9e6a-0046d554d3a4"
version = "0.11.0"
weakdeps = ["SpecialFunctions"]

    [deps.ColorVectorSpace.extensions]
    SpecialFunctionsExt = "SpecialFunctions"

[[deps.Colors]]
deps = ["ColorTypes", "FixedPointNumbers", "Reexport"]
git-tree-sha1 = "37ea44092930b1811e666c3bc38065d7d87fcc74"
uuid = "5ae59095-9a9b-59fe-a467-6f913c188581"
version = "0.13.1"

[[deps.CommonSolve]]
deps = ["PrecompileTools"]
git-tree-sha1 = "6c389fa857f6ca5a95474b52a52023fd77f24cb7"
uuid = "38540f10-b2f7-11e9-35d8-d573e4eb0ff2"
version = "0.2.14"

[[deps.CompilerSupportLibraries_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "e66e0078-7015-5450-92f7-15fbd957f2ae"
version = "1.1.1+0"

[[deps.CompositionsBase]]
git-tree-sha1 = "802bb88cd69dfd1509f6670416bd4434015693ad"
uuid = "a33af91c-f02d-484b-be07-31d278c5ca2b"
version = "0.1.2"
weakdeps = ["InverseFunctions"]

    [deps.CompositionsBase.extensions]
    CompositionsBaseInverseFunctionsExt = "InverseFunctions"

[[deps.ConstructionBase]]
git-tree-sha1 = "b4b092499347b18a015186eae3042f72267106cb"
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
uuid = "d38c429a-6771-53c6-b99e-75d170b6e991"
version = "0.6.3"

[[deps.DataAPI]]
git-tree-sha1 = "abe83f3a2f1b857aac70ef8b269080af17764bbe"
uuid = "9a962f9c-6df0-11e9-0e5d-c546b8b5ee8a"
version = "1.16.0"

[[deps.DataStructures]]
deps = ["OrderedCollections"]
git-tree-sha1 = "b0bc6d2cad1fed8b7fd59a1551a991cb3d2809e6"
uuid = "864edb3b-99cc-5e75-8d2d-829cb0a9cfe8"
version = "0.19.6"

[[deps.Dates]]
deps = ["Printf"]
uuid = "ade2ca70-3891-5945-98fb-dc099432e06a"
version = "1.11.0"

[[deps.Dbus_jll]]
deps = ["Artifacts", "Expat_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "473e9afc9cf30814eb67ffa5f2db7df82c3ad9fd"
uuid = "ee1fde0b-3d02-5ea6-8484-8dfef6360eab"
version = "1.16.2+0"

[[deps.DelimitedFiles]]
deps = ["Mmap"]
git-tree-sha1 = "9e2f36d3c96a820c678f2f1f1782582fcf685bae"
uuid = "8bb1440f-4735-579b-a4ab-409b98df4dab"
version = "1.9.1"

[[deps.Distributions]]
deps = ["AliasTables", "FillArrays", "LinearAlgebra", "PDMats", "Printf", "QuadGK", "Random", "Roots", "SpecialFunctions", "Statistics", "StatsAPI", "StatsBase", "StatsFuns"]
git-tree-sha1 = "a958ab3a40c755563f5e1405c0846cb0446bf19d"
uuid = "31c24e10-a181-5473-b8eb-7969acd0382f"
version = "0.25.131"

    [deps.Distributions.extensions]
    DistributionsChainRulesCoreExt = "ChainRulesCore"
    DistributionsDensityInterfaceExt = "DensityInterface"
    DistributionsSparseConnectivityTracerExt = "SparseConnectivityTracer"
    DistributionsTestExt = "Test"

    [deps.Distributions.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    DensityInterface = "b429d917-457f-4dbc-8f4c-0cc954292b1d"
    SparseConnectivityTracer = "9f842d2f-2579-4b1d-911e-f412cf18a3f5"
    Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"

[[deps.DocStringExtensions]]
git-tree-sha1 = "7442a5dfe1ebb773c29cc2962a8980f47221d76c"
uuid = "ffbed154-4ef7-542d-bbb7-c09d3a79fcae"
version = "0.9.5"

[[deps.Downloads]]
deps = ["ArgTools", "FileWatching", "LibCURL", "NetworkOptions"]
uuid = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
version = "1.6.0"

[[deps.EpollShim_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "8a4be429317c42cfae6a7fc03c31bad1970c310d"
uuid = "2702e6a9-849d-5ed8-8c21-79e8b8f9ee43"
version = "0.0.20230411+1"

[[deps.Expat_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "2bfb1e047e2ad0a5ca94365340bde8005d637568"
uuid = "2e619515-83b5-522b-bb60-26c02a35a201"
version = "2.8.4+0"

[[deps.FFMPEG]]
deps = ["FFMPEG_jll"]
git-tree-sha1 = "95ecf07c2eea562b5adbd0696af6db62c0f52560"
uuid = "c87230d0-a227-11e9-1b43-d7ebe4e7570a"
version = "0.4.5"

[[deps.FFMPEG_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "JLLWrappers", "LAME_jll", "Libdl", "Ogg_jll", "OpenSSL_jll", "Opus_jll", "PCRE2_jll", "Zlib_jll", "libaom_jll", "libass_jll", "libfdk_aac_jll", "libva_jll", "libvorbis_jll", "x264_jll", "x265_jll"]
git-tree-sha1 = "7a58e45171b63ed4782f2d36fdee8713a469e6e0"
uuid = "b22a6f82-2f65-5046-a5b2-351ab43fb4e5"
version = "8.1.2+0"

[[deps.FileWatching]]
uuid = "7b1f6079-737a-58dc-b8bc-7a2ca5c1b5ee"
version = "1.11.0"

[[deps.FillArrays]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "5bad39456d9f0166184fce2248783dd9862645c1"
uuid = "1a297f60-69ca-5386-bcde-b61e274b549b"
version = "1.17.0"

    [deps.FillArrays.extensions]
    FillArraysPDMatsExt = "PDMats"
    FillArraysSparseArraysExt = "SparseArrays"
    FillArraysStaticArraysExt = "StaticArrays"
    FillArraysStatisticsExt = "Statistics"

    [deps.FillArrays.weakdeps]
    PDMats = "90014a1f-27ba-587c-ab20-58faa44d9150"
    SparseArrays = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
    StaticArrays = "90137ffa-7385-5640-81b9-e52037218182"
    Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"

[[deps.FixedPointNumbers]]
deps = ["Random", "Statistics"]
git-tree-sha1 = "59af96b98217c6ef4ae0dfe065ac7c20831d1a84"
uuid = "53c48c17-4a7d-5ca2-90c5-79b7896eea93"
version = "0.8.6"

[[deps.Fontconfig_jll]]
deps = ["Artifacts", "Bzip2_jll", "Expat_jll", "FreeType2_jll", "JLLWrappers", "Libdl", "Libuuid_jll", "Zlib_jll"]
git-tree-sha1 = "f85dac9a96a01087df6e3a749840015a0ca3817d"
uuid = "a3f928ae-7b40-5064-980b-68af3947d34b"
version = "2.17.1+0"

[[deps.Format]]
git-tree-sha1 = "9c68794ef81b08086aeb32eeaf33531668d5f5fc"
uuid = "1fa38f19-a742-5d3f-a2b9-30dd87b9d5f8"
version = "1.3.7"

[[deps.FreeType2_jll]]
deps = ["Artifacts", "Bzip2_jll", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "70329abc09b886fd2c5d94ad2d9527639c421e3e"
uuid = "d7e528f0-a631-5988-bf34-fe36492bcfd7"
version = "2.14.3+1"

[[deps.FriBidi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "7a214fdac5ed5f59a22c2d9a885a16da1c74bbc7"
uuid = "559328eb-81f9-559d-9380-de523a88c83c"
version = "1.0.17+0"

[[deps.GLFW_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Libglvnd_jll", "Xorg_libXcursor_jll", "Xorg_libXi_jll", "Xorg_libXinerama_jll", "Xorg_libXrandr_jll", "libdecor_jll", "xkbcommon_jll"]
git-tree-sha1 = "64bbbb7d1499297751b536dd39c58b20750ab1db"
uuid = "0656b61e-2033-5cc2-a64a-77c0f6c09b89"
version = "3.5.1+0"

[[deps.GR]]
deps = ["Artifacts", "Base64", "DelimitedFiles", "Downloads", "GR_jll", "JSON", "Libdl", "LinearAlgebra", "Preferences", "Printf", "Qt6Wayland_jll", "Random", "Serialization", "Sockets", "TOML", "Tar", "Test", "p7zip_jll"]
git-tree-sha1 = "4d777f73c46b46b8b5276206059cf8a195499314"
uuid = "28b8d3ca-fb5f-59d9-8090-bfdbd6d07a71"
version = "0.73.27"

    [deps.GR.extensions]
    IJuliaExt = "IJulia"

    [deps.GR.weakdeps]
    IJulia = "7073ff75-c697-5162-941a-fcdaad2a7d2a"

[[deps.GR_jll]]
deps = ["Artifacts", "Bzip2_jll", "Cairo_jll", "FFMPEG_jll", "Fontconfig_jll", "FreeType2_jll", "GLFW_jll", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Libtiff_jll", "Pixman_jll", "Qt6Base_jll", "Zlib_jll", "libpng_jll"]
git-tree-sha1 = "f8eb8f7ba13ea75083531647fc8faeda8d541f07"
uuid = "d2c73de3-f751-5644-a686-071e5b155ba9"
version = "0.73.27+0"

[[deps.Gamma]]
deps = ["LogExpFunctions"]
git-tree-sha1 = "becc397f7cfb06e343496ae6ffb04818a851da51"
uuid = "a0844989-3bd2-4988-8bea-c9407ab0941b"
version = "1.2.0"

[[deps.GettextRuntime_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "Libdl", "Libiconv_jll"]
git-tree-sha1 = "45288942190db7c5f760f59c04495064eedf9340"
uuid = "b0724c58-0f36-5564-988d-3bb0596ebc4a"
version = "0.22.4+0"

[[deps.Ghostscript_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "Libdl", "Zlib_jll"]
git-tree-sha1 = "38044a04637976140074d0b0621c1edf0eb531fd"
uuid = "61579ee1-b43e-5ca0-a5da-69d92c66a64b"
version = "9.55.1+0"

[[deps.Glib_jll]]
deps = ["Artifacts", "GettextRuntime_jll", "JLLWrappers", "Libdl", "Libffi_jll", "Libiconv_jll", "Libmount_jll", "PCRE2_jll", "Zlib_jll"]
git-tree-sha1 = "090526e65de8f69648ac156daae153de8b56df62"
uuid = "7746bdde-850d-59dc-9ae8-88ece973131d"
version = "2.88.3+0"

[[deps.Graphite2_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "69ffb934a5c5b7e086a0b4fee3427db2556fba6e"
uuid = "3b182d85-2403-5c21-9c21-1e1f0cc25472"
version = "1.3.16+0"

[[deps.HarfBuzz_jll]]
deps = ["Artifacts", "Cairo_jll", "Fontconfig_jll", "FreeType2_jll", "Glib_jll", "Graphite2_jll", "JLLWrappers", "Libdl", "Libffi_jll"]
git-tree-sha1 = "9d9531a9cb63a9edc33836414e82a07e81710de2"
uuid = "2e76f6c2-a576-52d4-95c1-20adfe4de566"
version = "100.14004.0+0"

[[deps.HypergeometricFunctions]]
deps = ["Gamma", "LinearAlgebra"]
git-tree-sha1 = "31bb6c92405c084617facc1d7ed9eb6c402d061e"
uuid = "34004b35-14d8-5ef3-9330-4cdb6864b03a"
version = "0.3.30"

[[deps.Hyperscript]]
deps = ["Test"]
git-tree-sha1 = "179267cfa5e712760cd43dcae385d7ea90cc25a4"
uuid = "47d2ed2b-36de-50cf-bf87-49c2cf4b8b91"
version = "0.0.5"

[[deps.HypertextLiteral]]
deps = ["Tricks"]
git-tree-sha1 = "d1a86724f81bcd184a38fd284ce183ec067d71a0"
uuid = "ac1192a8-f4b3-4bfe-ba22-af5b92cd3ab2"
version = "1.0.0"

[[deps.IOCapture]]
deps = ["Logging", "Random"]
git-tree-sha1 = "0ee181ec08df7d7c911901ea38baf16f755114dc"
uuid = "b5f81e59-6552-4d32-b1f0-c071b021bf89"
version = "1.0.0"

[[deps.InteractiveUtils]]
deps = ["Markdown"]
uuid = "b77e0a4c-d291-57a0-90e8-8db25a27a240"
version = "1.11.0"

[[deps.InverseFunctions]]
git-tree-sha1 = "a779299d77cd080bf77b97535acecd73e1c5e5cb"
uuid = "3587e190-3f89-42d0-90ee-14403ec27112"
version = "0.1.17"
weakdeps = ["Dates", "Test"]

    [deps.InverseFunctions.extensions]
    InverseFunctionsDatesExt = "Dates"
    InverseFunctionsTestExt = "Test"

[[deps.IrrationalConstants]]
git-tree-sha1 = "b2d91fe939cae05960e760110b328288867b5758"
uuid = "92d709cd-6900-40b7-9082-c6be49f344b6"
version = "0.2.6"

[[deps.JLFzf]]
deps = ["REPL", "Random", "fzf_jll"]
git-tree-sha1 = "82f7acdc599b65e0f8ccd270ffa1467c21cb647b"
uuid = "1019f520-868f-41f5-a6de-eb00f4b6a39c"
version = "0.1.11"

[[deps.JLLWrappers]]
deps = ["Artifacts", "Preferences"]
git-tree-sha1 = "7204148362dafe5fe6a273f855b8ccbe4df8173e"
uuid = "692b3bcd-3c85-4b1f-b108-f13ce0eb3210"
version = "1.8.0"

[[deps.JSON]]
deps = ["Dates", "Logging", "Parsers", "PrecompileTools", "StructUtils", "UUIDs", "Unicode"]
git-tree-sha1 = "88352712893ec50bee3680605891eaf0e9ed6368"
uuid = "682c06a0-de6a-54ab-a142-c8b1cf79cde6"
version = "1.8.0"

    [deps.JSON.extensions]
    JSONArrowExt = ["ArrowTypes"]

    [deps.JSON.weakdeps]
    ArrowTypes = "31f734f8-188a-4ce0-8406-c8a06bd891cd"

[[deps.JpegTurbo_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "037babc10853eeb8e585418922246cb97b8e5b74"
uuid = "aacddb02-875f-59d6-b918-886e6ef4fbf8"
version = "3.2.0+1"

[[deps.LAME_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "059aabebaa7c82ccb853dd4a0ee9d17796f7e1bc"
uuid = "c1c5ebd0-6772-5130-a774-d5fcae4a789d"
version = "3.100.3+0"

[[deps.LERC_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "39bca05343661c347aae0bca57a5994a0bf4f08d"
uuid = "88015f11-f218-50d7-93a8-a6af411a945d"
version = "4.2.0+0"

[[deps.LLVMOpenMP_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e5b100780d4d30d63b4618d7930d48af409c1772"
uuid = "1d63c593-3942-5779-bab2-d838dc0a180e"
version = "23.1.1+0"

[[deps.LaTeXStrings]]
git-tree-sha1 = "f88f3ccef05a6a72a0cf0ed417c8fd68530f4ab2"
uuid = "b964fa9f-0449-5b57-a5c2-d3ea65f4040f"
version = "1.4.1"

[[deps.Latexify]]
deps = ["Format", "Ghostscript_jll", "InteractiveUtils", "LaTeXStrings", "MacroTools", "Markdown", "OrderedCollections", "Requires"]
git-tree-sha1 = "df7566479bd64f20bd16b09960145e70160ffb3b"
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
version = "0.6.4"

[[deps.LibCURL_jll]]
deps = ["Artifacts", "LibSSH2_jll", "Libdl", "MbedTLS_jll", "Zlib_jll", "nghttp2_jll"]
uuid = "deac9b47-8bc7-5906-a0fe-35ac56dc84c0"
version = "8.6.0+0"

[[deps.LibGit2]]
deps = ["Base64", "LibGit2_jll", "NetworkOptions", "Printf", "SHA"]
uuid = "76f85450-5226-5b5a-8eaa-529ad045b433"
version = "1.11.0"

[[deps.LibGit2_jll]]
deps = ["Artifacts", "LibSSH2_jll", "Libdl", "MbedTLS_jll"]
uuid = "e37daf67-58a4-590a-8e99-b0245dd2ffc5"
version = "1.7.2+0"

[[deps.LibSSH2_jll]]
deps = ["Artifacts", "Libdl", "MbedTLS_jll"]
uuid = "29816b5a-b9ab-546f-933c-edad1886dfa8"
version = "1.11.0+1"

[[deps.Libdl]]
uuid = "8f399da3-3557-5675-b5ff-fb832c97cbdb"
version = "1.11.0"

[[deps.Libffi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "c8da7e6a91781c41a863611c7e966098d783c57a"
uuid = "e9f186c6-92d2-5b65-8a66-fee21dc1b490"
version = "3.4.7+0"

[[deps.Libglvnd_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll", "Xorg_libXext_jll"]
git-tree-sha1 = "d36c21b9e7c172a44a10484125024495e2625ac0"
uuid = "7e76a0d4-f3c7-5321-8279-8d96eeed0f29"
version = "1.7.1+1"

[[deps.Libiconv_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "be484f5c92fad0bd8acfef35fe017900b0b73809"
uuid = "94ce4f54-9a6c-5748-9c1c-f9c7231a4531"
version = "1.18.0+0"

[[deps.Libmount_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "cc3ad4faf30015a3e8094c9b5b7f19e85bdf2386"
uuid = "4b2f31a3-9ecc-558c-b454-b3730dcb73e9"
version = "2.42.0+0"

[[deps.Libtiff_jll]]
deps = ["Artifacts", "JLLWrappers", "JpegTurbo_jll", "LERC_jll", "Libdl", "XZ_jll", "Zlib_jll", "Zstd_jll"]
git-tree-sha1 = "aebd334d06cee9f24cea70bd19a39749daf73881"
uuid = "89763e89-9b03-5906-acba-b20f662cd828"
version = "4.7.3+0"

[[deps.Libuuid_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "d620582b1f0cbe2c72dd1d5bd195a9ce73370ab1"
uuid = "38a345b3-de98-5d2b-a5d3-14cd9215e700"
version = "2.42.0+0"

[[deps.LinearAlgebra]]
deps = ["Libdl", "OpenBLAS_jll", "libblastrampoline_jll"]
uuid = "37e2e46d-f89d-539d-b4ee-838fcccc9c8e"
version = "1.11.0"

[[deps.LogExpFunctions]]
deps = ["DocStringExtensions", "IrrationalConstants", "LinearAlgebra"]
git-tree-sha1 = "bba2d9aa057d8f126415de240573e86a8f39d2a1"
uuid = "2ab3a3ac-af41-5b50-aa03-7779005ae688"
version = "1.0.1"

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
uuid = "6c6e2e6c-3030-632d-7369-2d6c69616d65"
version = "1.1.0"

[[deps.MacroTools]]
git-tree-sha1 = "1e0228a030642014fe5cfe68c2c0a818f9e3f522"
uuid = "1914dd2f-81c6-5fcd-8719-6d5c9610ff09"
version = "0.5.16"

[[deps.Markdown]]
deps = ["Base64"]
uuid = "d6f4376e-aef5-505a-96c1-9c027394607a"
version = "1.11.0"

[[deps.MbedTLS_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "c8ffd9c3-330d-5841-b78e-0817d7145fa1"
version = "2.28.6+0"

[[deps.Measures]]
git-tree-sha1 = "b513cedd20d9c914783d8ad83d08120702bf2c77"
uuid = "442fdcdd-2543-5da2-b0f3-8c86c306513e"
version = "0.3.3"

[[deps.Missings]]
deps = ["DataAPI"]
git-tree-sha1 = "ec4f7fbeab05d7747bdf98eb74d130a2a2ed298d"
uuid = "e1d29d7a-bbdc-5cf2-9ac0-f12de2c33e28"
version = "1.2.0"

[[deps.Mmap]]
uuid = "a63ad114-7e13-5084-954f-fe012c677804"
version = "1.11.0"

[[deps.MozillaCACerts_jll]]
uuid = "14a3606d-f60d-562e-9121-12d972cd8159"
version = "2023.12.12"

[[deps.NaNMath]]
deps = ["OpenLibm_jll"]
git-tree-sha1 = "dbd2e8cd2c1c27f0b584f6661b4309609c5a685e"
uuid = "77ba4419-2d1f-58cd-9bb1-8ffee604a2e3"
version = "1.1.4"

[[deps.NetworkOptions]]
uuid = "ca575930-c2e3-43a9-ace4-1e988b2c1908"
version = "1.2.0"

[[deps.Ogg_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b6aa4566bb7ae78498a5e68943863fa8b5231b59"
uuid = "e7412a2a-1a6e-54c0-be00-318e2571c051"
version = "1.3.6+0"

[[deps.OpenBLAS_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Libdl"]
uuid = "4536629a-c528-5b80-bd46-f80d51c5b363"
version = "0.3.27+1"

[[deps.OpenLibm_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "05823500-19ac-5b8b-9628-191a04bc5112"
version = "0.8.1+2"

[[deps.OpenSSL_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "7787087cbc5ec110986e94d9aa1f17639a79c5de"
uuid = "458c3c95-2e84-50aa-8efc-19380b2a3a95"
version = "3.5.8+0"

[[deps.OpenSpecFun_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1346c9208249809840c91b26703912dff463d335"
uuid = "efe28fd5-8261-553b-a9e1-b2916fc3738e"
version = "0.5.6+0"

[[deps.Opus_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e2bb57a313a74b8104064b7efd01406c0a50d2ff"
uuid = "91d4177d-7536-5919-b921-800302f37372"
version = "1.6.1+0"

[[deps.OrderedCollections]]
git-tree-sha1 = "05f45c2e0de6259db764adbfd2f1dc6d3f8de13c"
uuid = "bac558e1-5e72-5ebc-8fee-abe8a469f55d"
version = "2.0.1"

[[deps.PCRE2_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "efcefdf7-47ab-520b-bdef-62a2eaa19f15"
version = "10.42.0+1"

[[deps.PDMats]]
deps = ["LinearAlgebra", "SparseArrays", "SuiteSparse"]
git-tree-sha1 = "123266c25174ef6c8d4718920abc206452cf8de6"
uuid = "90014a1f-27ba-587c-ab20-58faa44d9150"
version = "0.11.41"
weakdeps = ["StatsBase"]

    [deps.PDMats.extensions]
    StatsBaseExt = "StatsBase"

[[deps.Pango_jll]]
deps = ["Artifacts", "Cairo_jll", "Fontconfig_jll", "FreeType2_jll", "FriBidi_jll", "Glib_jll", "HarfBuzz_jll", "JLLWrappers", "Libdl"]
git-tree-sha1 = "1912a9f1b9ca55005b03ba075f8e19993583e237"
uuid = "36c8627f-9965-5494-a995-c6b170f724f3"
version = "1.58.2+0"

[[deps.Parsers]]
deps = ["Dates", "PrecompileTools"]
git-tree-sha1 = "663e8b48b789916221e0765393b289ca6c88f24e"
uuid = "69de0a69-1ddd-5017-9359-2bf0b02dc9f0"
version = "3.0.0"

[[deps.Pixman_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "JLLWrappers", "LLVMOpenMP_jll", "Libdl"]
git-tree-sha1 = "e4a6721aa89e62e5d4217c0b21bd714263779dda"
uuid = "30392449-352a-5448-841d-b1acce4e97dc"
version = "0.46.4+0"

[[deps.Pkg]]
deps = ["Artifacts", "Dates", "Downloads", "FileWatching", "LibGit2", "Libdl", "Logging", "Markdown", "Printf", "Random", "SHA", "TOML", "Tar", "UUIDs", "p7zip_jll"]
uuid = "44cfe95a-1eb2-52ea-b672-e2afdf69b78f"
version = "1.11.0"
weakdeps = ["REPL"]

    [deps.Pkg.extensions]
    REPLExt = "REPL"

[[deps.PlotThemes]]
deps = ["PlotUtils", "Statistics"]
git-tree-sha1 = "41031ef3a1be6f5bbbf3e8073f210556daeae5ca"
uuid = "ccf2f8ad-2431-5c83-bf29-c5338b663b6a"
version = "3.3.0"

[[deps.PlotUtils]]
deps = ["ColorSchemes", "Colors", "Dates", "PrecompileTools", "Printf", "Reexport", "Statistics"]
git-tree-sha1 = "f20e945b895d2009c6c28d8bbf40a5cd846f7c2f"
uuid = "995b91a9-d308-5afd-9ec6-746e21dbc043"
version = "1.5.0"

[[deps.Plots]]
deps = ["Base64", "Contour", "Dates", "Downloads", "FFMPEG", "FixedPointNumbers", "GR", "JLFzf", "JSON", "LaTeXStrings", "Latexify", "LinearAlgebra", "Measures", "NaNMath", "Pkg", "PlotThemes", "PlotUtils", "PrecompileTools", "Printf", "REPL", "Random", "RecipesBase", "RecipesPipeline", "Reexport", "RelocatableFolders", "Requires", "Scratch", "Showoff", "SparseArrays", "Statistics", "StatsBase", "TOML", "UUIDs", "UnicodeFun", "Unzip"]
git-tree-sha1 = "83bd514e8ff16b5858ac54c53fa0bcf6002a3b00"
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
uuid = "7f904dfe-b85e-4ff6-b463-dae2292396a8"
version = "0.7.83"

[[deps.PrecompileTools]]
deps = ["Preferences"]
git-tree-sha1 = "5aa36f7049a63a1528fe8f7c3f2113413ffd4e1f"
uuid = "aea7be01-6a6a-4083-8856-8a6e6704d82a"
version = "1.2.1"

[[deps.Preferences]]
deps = ["TOML"]
git-tree-sha1 = "5005266de4bfe50e53ff44a5cb5c540b6e47a254"
uuid = "21216c6a-2e73-6563-6e65-726566657250"
version = "1.6.0"

[[deps.Printf]]
deps = ["Unicode"]
uuid = "de0858da-6303-5e67-8744-51eddeeeb8d7"
version = "1.11.0"

[[deps.PtrArrays]]
git-tree-sha1 = "4fbbafbc6251b883f4d2705356f3641f3652a7fe"
uuid = "43287f4e-b6f4-7ad1-bb20-aadabca52c3d"
version = "1.4.0"

[[deps.Qt6Base_jll]]
deps = ["Artifacts", "CompilerSupportLibraries_jll", "Fontconfig_jll", "Glib_jll", "JLLWrappers", "Libdl", "Libglvnd_jll", "OpenSSL_jll", "Vulkan_Loader_jll", "Xorg_libSM_jll", "Xorg_libXext_jll", "Xorg_libXrender_jll", "Xorg_libxcb_jll", "Xorg_xcb_util_cursor_jll", "Xorg_xcb_util_image_jll", "Xorg_xcb_util_keysyms_jll", "Xorg_xcb_util_renderutil_jll", "Xorg_xcb_util_wm_jll", "Zlib_jll", "libinput_jll", "xkbcommon_jll"]
git-tree-sha1 = "144895f6166994730ee7ff8113b981fc360638f1"
uuid = "c0090381-4147-56d7-9ebc-da0b1113ec56"
version = "6.10.2+2"

[[deps.Qt6Declarative_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll", "Qt6ShaderTools_jll", "Qt6Svg_jll"]
git-tree-sha1 = "159d253ab126d5b29230cf53521899bea4ef4648"
uuid = "629bc702-f1f5-5709-abd5-49b8460ea067"
version = "6.10.2+2"

[[deps.Qt6ShaderTools_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll"]
git-tree-sha1 = "4d85eedf69d875982c46643f6b4f66919d7e157b"
uuid = "ce943373-25bb-56aa-8eca-768745ed7b5a"
version = "6.10.2+1"

[[deps.Qt6Svg_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll"]
git-tree-sha1 = "81587ff5ff25a4e1115ce191e36285ede0334c9d"
uuid = "6de9746b-f93d-5813-b365-ba18ad4a9cf3"
version = "6.10.2+0"

[[deps.Qt6Wayland_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Qt6Base_jll", "Qt6Declarative_jll"]
git-tree-sha1 = "672c938b4b4e3e0169a07a5f227029d4905456f2"
uuid = "e99dba38-086e-5de3-a5b1-6e4c66e897c3"
version = "6.10.2+1"

[[deps.QuadGK]]
deps = ["DataStructures", "LinearAlgebra"]
git-tree-sha1 = "5e8e8b0ab68215d7a2b14b9921a946fee794749e"
uuid = "1fd47b50-473d-5c70-9696-f719f8f3bcdc"
version = "2.11.3"

    [deps.QuadGK.extensions]
    QuadGKEnzymeExt = "Enzyme"

    [deps.QuadGK.weakdeps]
    Enzyme = "7da242da-08ed-463a-9acd-ee780be4f1d9"

[[deps.REPL]]
deps = ["InteractiveUtils", "Markdown", "Sockets", "StyledStrings", "Unicode"]
uuid = "3fa0cd96-eef1-5676-8a61-b3b8758bbffb"
version = "1.11.0"

[[deps.Random]]
deps = ["SHA"]
uuid = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
version = "1.11.0"

[[deps.RecipesBase]]
deps = ["PrecompileTools"]
git-tree-sha1 = "5c3d09cc4f31f5fc6af001c250bf1278733100ff"
uuid = "3cdcf5f2-1ef4-517c-9805-6587b60abb01"
version = "1.3.4"

[[deps.RecipesPipeline]]
deps = ["Dates", "NaNMath", "PlotUtils", "PrecompileTools", "RecipesBase"]
git-tree-sha1 = "45cf9fd0ca5839d06ef333c8201714e888486342"
uuid = "01d81517-befc-4cb6-b9ec-a95719d0359c"
version = "0.6.12"

[[deps.Reexport]]
git-tree-sha1 = "45e428421666073eab6f2da5c9d310d99bb12f9b"
uuid = "189a3867-3050-52da-a836-e630ba90ab69"
version = "1.2.2"

[[deps.RelocatableFolders]]
deps = ["SHA", "Scratch"]
git-tree-sha1 = "ffdaf70d81cf6ff22c2b6e733c900c3321cab864"
uuid = "05181044-ff0b-4ac5-8273-598c1e38db00"
version = "1.0.1"

[[deps.Requires]]
deps = ["UUIDs"]
git-tree-sha1 = "62389eeff14780bfe55195b7204c0d8738436d64"
uuid = "ae029012-a4dd-5104-9daa-d747884805df"
version = "1.3.1"

[[deps.Rmath]]
deps = ["Random", "Rmath_jll"]
git-tree-sha1 = "5b3d50eb374cea306873b371d3f8d3915a018f0b"
uuid = "79098fc4-a85e-5d69-aa6a-4863f24498fa"
version = "0.9.0"

[[deps.Rmath_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "6d40b2fe70437b01397d2a4d5b020008da4e7019"
uuid = "f50d1b31-88e8-58de-be2c-1cc44531875f"
version = "0.5.2+0"

[[deps.Roots]]
deps = ["Accessors", "CommonSolve", "Printf"]
git-tree-sha1 = "4db094d5e079abbda658acfe1c4d098430417717"
uuid = "f2b01f46-fcfa-551c-844a-d8ac1e96c665"
version = "3.0.8"

    [deps.Roots.extensions]
    RootsChainRulesCoreExt = "ChainRulesCore"
    RootsForwardDiffExt = "ForwardDiff"
    RootsIntervalRootFindingExt = "IntervalRootFinding"
    RootsSymPyExt = "SymPy"
    RootsSymPyPythonCallExt = "SymPyPythonCall"
    RootsUnitfulExt = "Unitful"

    [deps.Roots.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    ForwardDiff = "f6369f11-7733-5829-9624-2563aa707210"
    IntervalRootFinding = "d2bf35a9-74e0-55ec-b149-d360ff49b807"
    SymPy = "24249f21-da20-56a4-8eb1-6a02cf4ae2e6"
    SymPyPythonCall = "bc8888f7-b21e-4b7c-a06a-5d9c9496438c"
    Unitful = "1986cc42-f94f-5a68-af5c-568840ba703d"

[[deps.SHA]]
uuid = "ea8e919c-243c-51af-8825-aaa63cd721ce"
version = "0.7.0"

[[deps.Scratch]]
deps = ["Dates"]
git-tree-sha1 = "9b81b8393e50b7d4e6d0a9f14e192294d3b7c109"
uuid = "6c6a2e73-6563-6170-7368-637461726353"
version = "1.3.0"

[[deps.Serialization]]
uuid = "9e88b42a-f829-5b0c-bbe9-9e923198166b"
version = "1.11.0"

[[deps.Showoff]]
deps = ["Dates"]
git-tree-sha1 = "8238217340ad0aaabe11afe39c1098b5bc9f4c8e"
uuid = "992d4aef-0814-514b-bc4d-f2e9a6c4116f"
version = "1.1.1"

[[deps.Sockets]]
uuid = "6462fe0b-24de-5631-8697-dd941f90decc"
version = "1.11.0"

[[deps.SortingAlgorithms]]
deps = ["DataStructures"]
git-tree-sha1 = "13cd91cc9be159e3f4d95b857fa2aa383b53772a"
uuid = "a2af1166-a08f-5f64-846c-94a0d3cef48c"
version = "1.2.3"

[[deps.SparseArrays]]
deps = ["Libdl", "LinearAlgebra", "Random", "Serialization", "SuiteSparse_jll"]
uuid = "2f01184e-e22b-5df5-ae63-d93ebab69eaf"
version = "1.11.0"

[[deps.SpecialFunctions]]
deps = ["IrrationalConstants", "LogExpFunctions", "OpenLibm_jll", "OpenSpecFun_jll"]
git-tree-sha1 = "429071b23f4c9a13fb6582f807cc2ef454082408"
uuid = "276daf66-3868-5448-9aa4-cd146d93841b"
version = "2.9.0"

    [deps.SpecialFunctions.extensions]
    SpecialFunctionsChainRulesCoreExt = "ChainRulesCore"

    [deps.SpecialFunctions.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"

[[deps.Statistics]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "e2b53ce13a53367e96601081e33d34746b571bad"
uuid = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"
version = "1.11.5"
weakdeps = ["SparseArrays"]

    [deps.Statistics.extensions]
    SparseArraysExt = ["SparseArrays"]

[[deps.StatsAPI]]
deps = ["LinearAlgebra"]
git-tree-sha1 = "178ed29fd5b2a2cfc3bd31c13375ae925623ff36"
uuid = "82ae8749-77ed-4fe6-ae5f-f523153014b0"
version = "1.8.0"

[[deps.StatsBase]]
deps = ["AliasTables", "DataAPI", "DataStructures", "IrrationalConstants", "LinearAlgebra", "LogExpFunctions", "Missings", "Printf", "Random", "SortingAlgorithms", "SparseArrays", "Statistics", "StatsAPI"]
git-tree-sha1 = "adb9da019510162e67a4493fc235c23203d8b09e"
uuid = "2913bbd2-ae8a-5f71-8c99-4fb6c76f3a91"
version = "0.34.13"

[[deps.StatsFuns]]
deps = ["HypergeometricFunctions", "IrrationalConstants", "LogExpFunctions", "Reexport", "Rmath", "SpecialFunctions"]
git-tree-sha1 = "91a5737baed20ee31f3faea0e51f57461f6a689e"
uuid = "4c63d2b9-4356-54db-8cca-17b64c39e42c"
version = "2.2.1"

    [deps.StatsFuns.extensions]
    StatsFunsChainRulesCoreExt = "ChainRulesCore"
    StatsFunsInverseFunctionsExt = "InverseFunctions"

    [deps.StatsFuns.weakdeps]
    ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
    InverseFunctions = "3587e190-3f89-42d0-90ee-14403ec27112"

[[deps.StructUtils]]
deps = ["Dates", "UUIDs"]
git-tree-sha1 = "2d0fc55c61321ba245c47be599570d11bac50303"
uuid = "ec057cc2-7a8d-4b58-b3b3-92acb9f63b42"
version = "2.8.5"

    [deps.StructUtils.extensions]
    StructUtilsMeasurementsExt = ["Measurements"]
    StructUtilsStaticArraysCoreExt = ["StaticArraysCore"]
    StructUtilsTablesExt = ["Tables"]

    [deps.StructUtils.weakdeps]
    Measurements = "eff96d63-e80a-5855-80a2-b1b0885c5ab7"
    StaticArraysCore = "1e83bf80-4336-4d27-bf5d-d5a4f845583c"
    Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"

[[deps.StyledStrings]]
uuid = "f489334b-da3d-4c2e-b8f0-e476e12c162b"
version = "1.11.0"

[[deps.SuiteSparse]]
deps = ["Libdl", "LinearAlgebra", "Serialization", "SparseArrays"]
uuid = "4607b0f0-06f3-5cda-b6b1-a6196a1729e9"

[[deps.SuiteSparse_jll]]
deps = ["Artifacts", "Libdl", "libblastrampoline_jll"]
uuid = "bea87d4a-7f5b-5778-9afe-8cc45184846c"
version = "7.7.0+0"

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
uuid = "62fd8b95-f654-4bbd-a8a5-9c27f68ccd50"
version = "0.1.1"

[[deps.Test]]
deps = ["InteractiveUtils", "Logging", "Random", "Serialization"]
uuid = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
version = "1.11.0"

[[deps.Tricks]]
git-tree-sha1 = "311349fd1c93a31f783f977a71e8b062a57d4101"
uuid = "410a4b4d-49e4-4fbc-ab6d-cb71b17b3775"
version = "0.1.13"

[[deps.URIs]]
git-tree-sha1 = "908fec9df6c5de98548ead82a468c95ccf6cd263"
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
uuid = "1cfade01-22cf-5700-b092-accc4b62d6e1"
version = "0.4.1"

[[deps.Unzip]]
git-tree-sha1 = "ca0969166a028236229f63514992fc073799bb78"
uuid = "41fe7b60-77ed-43a1-b4f0-825fd5a5650d"
version = "0.2.0"

[[deps.Vulkan_Loader_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Wayland_jll", "Xorg_libX11_jll", "Xorg_libXrandr_jll", "xkbcommon_jll"]
git-tree-sha1 = "2f0486047a07670caad3a81a075d2e518acc5c59"
uuid = "a44049a8-05dd-5a78-86c9-5fde0876e88c"
version = "1.3.243+0"

[[deps.Wayland_jll]]
deps = ["Artifacts", "EpollShim_jll", "Expat_jll", "JLLWrappers", "Libdl", "Libffi_jll"]
git-tree-sha1 = "96478df35bbc2f3e1e791bc7a3d0eeee559e60e9"
uuid = "a2964d1f-97da-50d4-b82a-358c7fce9d89"
version = "1.24.0+0"

[[deps.XZ_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e52eca002a11c30a858185efdfb15311e1c7a6bf"
uuid = "ffd25f8a-64ca-5728-b0f7-c24cf3aae800"
version = "5.8.4+0"

[[deps.Xorg_libICE_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "a3ea76ee3f4facd7a64684f9af25310825ee3668"
uuid = "f67eecfb-183a-506d-b269-f58e52b52d7c"
version = "1.1.2+0"

[[deps.Xorg_libSM_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libICE_jll"]
git-tree-sha1 = "9c7ad99c629a44f81e7799eb05ec2746abb5d588"
uuid = "c834827a-8449-5923-a945-d239c165b7dd"
version = "1.2.6+0"

[[deps.Xorg_libX11_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll", "Xorg_xtrans_jll"]
git-tree-sha1 = "808090ede1d41644447dd5cbafced4731c56bd2f"
uuid = "4f6342f7-b3d2-589e-9d20-edeb45f2b2bc"
version = "1.8.13+0"

[[deps.Xorg_libXau_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "aa1261ebbac3ccc8d16558ae6799524c450ed16b"
uuid = "0c0b7dd1-d40b-584c-a123-a41640f87eec"
version = "1.0.13+0"

[[deps.Xorg_libXcursor_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXfixes_jll", "Xorg_libXrender_jll"]
git-tree-sha1 = "6c74ca84bbabc18c4547014765d194ff0b4dc9da"
uuid = "935fb764-8cf2-53bf-bb30-45bb1f8bf724"
version = "1.2.4+0"

[[deps.Xorg_libXdmcp_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "52858d64353db33a56e13c341d7bf44cd0d7b309"
uuid = "a3789734-cfe1-5b06-b2d0-1dd0d9d62d05"
version = "1.1.6+0"

[[deps.Xorg_libXext_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "1a4a26870bf1e5d26cd585e38038d399d7e65706"
uuid = "1082639a-0dae-5f34-9b06-72781eeb8cb3"
version = "1.3.8+0"

[[deps.Xorg_libXfixes_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "75e00946e43621e09d431d9b95818ee751e6b2ef"
uuid = "d091e8ba-531a-589c-9de9-94069b037ed8"
version = "6.0.2+0"

[[deps.Xorg_libXi_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll", "Xorg_libXfixes_jll"]
git-tree-sha1 = "dcb316b3ce0941f195537dda56bea4517fcd3ff5"
uuid = "a51aa0fd-4e3c-5386-b890-e753decda492"
version = "1.8.4+0"

[[deps.Xorg_libXinerama_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll"]
git-tree-sha1 = "0ba01bc7396896a4ace8aab67db31403c71628f4"
uuid = "d1454406-59df-5ea1-beac-c340f2130bc3"
version = "1.1.7+0"

[[deps.Xorg_libXrandr_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXext_jll", "Xorg_libXrender_jll"]
git-tree-sha1 = "6c174ef70c96c76f4c3f4d3cfbe09d018bcd1b53"
uuid = "ec84b674-ba8e-5d96-8ba1-2a689ba10484"
version = "1.5.6+0"

[[deps.Xorg_libXrender_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "7ed9347888fac59a618302ee38216dd0379c480d"
uuid = "ea2f1a96-1ddc-540d-b46f-429655e07cfa"
version = "0.9.12+0"

[[deps.Xorg_libpciaccess_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "58972370b81423fc546c56a60ed1a009450177c3"
uuid = "a65dc6b1-eb27-53a1-bb3e-dea574b5389e"
version = "0.19.0+0"

[[deps.Xorg_libxcb_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libXau_jll", "Xorg_libXdmcp_jll"]
git-tree-sha1 = "bfcaf7ec088eaba362093393fe11aa141fa15422"
uuid = "c7cfdc94-dc32-55de-ac96-5a1b8d977c5b"
version = "1.17.1+0"

[[deps.Xorg_libxkbfile_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll"]
git-tree-sha1 = "ed756a03e95fff88d8f738ebc2849431bdd4fd1a"
uuid = "cc61e674-0454-545c-8b26-ed2c68acab7a"
version = "1.2.0+0"

[[deps.Xorg_xcb_util_cursor_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_image_jll", "Xorg_xcb_util_jll", "Xorg_xcb_util_renderutil_jll"]
git-tree-sha1 = "9750dc53819eba4e9a20be42349a6d3b86c7cdf8"
uuid = "e920d4aa-a673-5f3a-b3d7-f755a4d47c43"
version = "0.1.6+0"

[[deps.Xorg_xcb_util_image_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "f4fc02e384b74418679983a97385644b67e1263b"
uuid = "12413925-8142-5f55-bb0e-6d7ca50bb09b"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll"]
git-tree-sha1 = "68da27247e7d8d8dafd1fcf0c3654ad6506f5f97"
uuid = "2def613f-5ad1-5310-b15b-b15d46f528f5"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_keysyms_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "44ec54b0e2acd408b0fb361e1e9244c60c9c3dd4"
uuid = "975044d2-76e6-5fbe-bf08-97ce7c6574c7"
version = "0.4.1+0"

[[deps.Xorg_xcb_util_renderutil_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "5b0263b6d080716a02544c55fdff2c8d7f9a16a0"
uuid = "0d47668e-0667-5a69-a72c-f761630bfb7e"
version = "0.3.10+0"

[[deps.Xorg_xcb_util_wm_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xcb_util_jll"]
git-tree-sha1 = "f233c83cad1fa0e70b7771e0e21b061a116f2763"
uuid = "c22f9ab0-d5fe-5066-847c-f4bb1cd4e361"
version = "0.4.2+0"

[[deps.Xorg_xkbcomp_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxkbfile_jll"]
git-tree-sha1 = "801a858fc9fb90c11ffddee1801bb06a738bda9b"
uuid = "35661453-b289-5fab-8a00-3d9160c6a3a4"
version = "1.4.7+0"

[[deps.Xorg_xkeyboard_config_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_xkbcomp_jll"]
git-tree-sha1 = "2e59214e017a55cb87474a00fa76035c82ac0e17"
uuid = "33bec58e-1273-512f-9401-5d533626f822"
version = "2.47.0+2"

[[deps.Xorg_xtrans_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "a63799ff68005991f9d9491b6e95bd3478d783cb"
uuid = "c5fb5394-a638-5e4d-96e5-b29de1b5cf10"
version = "1.6.0+0"

[[deps.Zlib_jll]]
deps = ["Libdl"]
uuid = "83775a58-1f1d-513f-b197-d71354ab007a"
version = "1.2.13+1"

[[deps.Zstd_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "446b23e73536f84e8037f5dce465e92275f6a308"
uuid = "3161d3a3-bdf6-5164-811a-617609db77b4"
version = "1.5.7+1"

[[deps.eudev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "c3b0e6196d50eab0c5ed34021aaa0bb463489510"
uuid = "35ca27e7-8b34-5b7f-bca9-bdc33f59eb06"
version = "3.2.14+0"

[[deps.fzf_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b6a34e0e0960190ac2a4363a1bd003504772d631"
uuid = "214eeab7-80f7-51ab-84ad-2988db7cef09"
version = "0.61.1+0"

[[deps.libaom_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "ef17c47d22224aaecc76e597ab21a072e025cf7b"
uuid = "a4ae2306-e953-59d6-aa16-d00cac43593b"
version = "3.14.1+0"

[[deps.libass_jll]]
deps = ["Artifacts", "Bzip2_jll", "FreeType2_jll", "FriBidi_jll", "HarfBuzz_jll", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "cb007192783c56d8249db4cf0e3495001edfe414"
uuid = "0ac62f75-1d6f-5e53-bd7c-93b484bb37c0"
version = "0.17.5+0"

[[deps.libblastrampoline_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "8e850b90-86db-534c-a0d3-1478176c7d93"
version = "5.11.0+0"

[[deps.libdecor_jll]]
deps = ["Artifacts", "Dbus_jll", "JLLWrappers", "Libdl", "Libglvnd_jll", "Pango_jll", "Wayland_jll", "xkbcommon_jll"]
git-tree-sha1 = "9bf7903af251d2050b467f76bdbe57ce541f7f4f"
uuid = "1183f4f0-6f2a-5f1a-908b-139f9cdfea6f"
version = "0.2.2+0"

[[deps.libdrm_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libpciaccess_jll"]
git-tree-sha1 = "28e57478e8a160d346a19c28b3fffb9273bcc9c2"
uuid = "8e53e030-5e6c-5a89-a30b-be5b7263a166"
version = "2.4.134+0"

[[deps.libevdev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "56d643b57b188d30cccc25e331d416d3d358e557"
uuid = "2db6ffa8-e38f-5e21-84af-90c45d0032cc"
version = "1.13.4+0"

[[deps.libfdk_aac_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "646634dd19587a56ee2f1199563ec056c5f228df"
uuid = "f638f0a6-7fb0-5443-88ba-1cc74229b280"
version = "2.0.4+0"

[[deps.libinput_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "eudev_jll", "libevdev_jll", "mtdev_jll"]
git-tree-sha1 = "91d05d7f4a9f67205bd6cf395e488009fe85b499"
uuid = "36db933b-70db-51c0-b978-0f229ee0e533"
version = "1.28.1+0"

[[deps.libpng_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Zlib_jll"]
git-tree-sha1 = "e51150d5ab85cee6fc36726850f0e627ad2e4aba"
uuid = "b53b4c65-9356-5827-b1ea-8c7a1a84506f"
version = "1.6.58+0"

[[deps.libva_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libX11_jll", "Xorg_libXext_jll", "Xorg_libXfixes_jll", "libdrm_jll"]
git-tree-sha1 = "7dbf96baae3310fe2fa0df0ccbb3c6288d5816c9"
uuid = "9a156e7d-b971-5f62-b2c9-67348b8fb97c"
version = "2.23.0+0"

[[deps.libvorbis_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Ogg_jll"]
git-tree-sha1 = "11e1772e7f3cc987e9d3de991dd4f6b2602663a5"
uuid = "f27f6e37-5d2b-51aa-960f-b287f2bc3b7a"
version = "1.3.8+0"

[[deps.mtdev_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "b4d631fd51f2e9cdd93724ae25b2efc198b059b1"
uuid = "009596ad-96f7-51b1-9f1b-5ce2d5e8a71e"
version = "1.1.7+0"

[[deps.nghttp2_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "8e850ede-7688-5339-a07c-302acd2aaf8d"
version = "1.59.0+0"

[[deps.p7zip_jll]]
deps = ["Artifacts", "Libdl"]
uuid = "3f19e933-33d8-53b3-aaab-bd5110c3b7a0"
version = "17.4.0+2"

[[deps.x264_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "14cc7083fc6dff3cc44f2bc435ee96d06ed79aa7"
uuid = "1270edf5-f2f9-52d2-97e9-ab00b5d0237a"
version = "10164.0.1+0"

[[deps.x265_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl"]
git-tree-sha1 = "e7b67590c14d487e734dcb925924c5dc43ec85f3"
uuid = "dfaa095f-4041-5dcd-9319-2fabd8486b76"
version = "4.1.0+0"

[[deps.xkbcommon_jll]]
deps = ["Artifacts", "JLLWrappers", "Libdl", "Xorg_libxcb_jll", "Xorg_xkeyboard_config_jll"]
git-tree-sha1 = "a1fc6507a40bf504527d0d4067d718f8e179b2b8"
uuid = "d8fb68d0-12a3-5cfd-a85a-d49703b185fd"
version = "1.13.0+0"
"""

# ╔═╡ Cell order:
# ╟─56dbc99f-805a-4747-b86e-ca7df5923ecb
# ╟─3c1b7a52-6d0e-4f6a-9b1d-2a8e5c7f4101
# ╟─812a9975-163b-4b3d-a7ba-a796b6440d84
# ╟─6b473530-5cd7-46e1-a105-d209e1d1570e
# ╟─19990fe2-d875-46de-a0e4-b16097e240db
# ╟─b3e34394-df9d-4efe-a059-80464a50cf8d
# ╟─8a6fe722-61a7-4359-87bc-8df7f86efef6
# ╟─e8e33005-c322-45d4-a032-01c9a6f55035
# ╟─7a4f6c83-1b2d-4e95-a0c7-93d5e8b21f03
# ╟─9b2d8e45-3c6f-4a17-b8e0-4f7a1c5d6204
# ╟─da85d155-61d5-4404-a7d7-ffeedc2c49c8
# ╟─b1c7f3a6-5e8d-4290-9a34-d2e6b0f87305
# ╟─c4e9a2d7-7f1b-4b63-8c15-e0a3d95b4a06
# ╟─d8f3b5e9-9a2c-4d71-a6b8-17c4e2f09307
# ╟─a832bbb4-605b-4576-b3de-62d07e30f844
# ╟─32091e1a-d113-45c6-b3da-6fb7bbd0b0d0
# ╟─6dca85d2-b1d5-495c-85a8-73d7a1bca1c5
# ╟─6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b0a
# ╟─e2a6c1f8-b4d3-4f08-9e57-8a1d6b3c5008
# ╟─6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b01
# ╟─6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b05
# ╟─6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b06
# ╟─6a1c3e50-4b7d-4f21-9c8a-1e2d3f4a5b07
# ╟─f5b8d3a1-c6e4-4a92-b0f3-25e7c9a1d609
# ╟─0a7c4e92-d8f5-4b1a-8c63-b9e2f4d7160a
# ╟─1d9f6b35-e0a7-4c2d-9f81-c3a5e7b8240b
# ╟─2e0a7c46-f1b8-4d3e-a092-d4b6f8c9350c
# ╟─7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c0a
# ╟─7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c05
# ╟─7b2d4f61-5c8e-4a32-8d9b-2f3e4a5b6c09
# ╟─40c2e9a8-13da-4f50-82b4-f6d8b0e1572e
# ╟─00000000-0000-0000-0000-000000000001
# ╟─00000000-0000-0000-0000-000000000002
