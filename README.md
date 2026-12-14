 # Julia: Solving Real-World Problems with Computation, Fall 2026 <br>*(course material work in progress)*

|  |  |
|:---|---|
| <h3>Real-world problems</h3><p>We will take applications such as climate change and show how you can participate in the big open source community looking to find solutions to challenging problems with exposure to github and parallel computing.</p> | <img alt="An interactive lecture about climate economics. You can see the user moving the global CO2 emissions in one graph, and a second graph with global temperatures over 200 years responds." src="https://user-images.githubusercontent.com/6933510/136199652-0a1275ad-8452-4c9b-ac68-d33ed22f1d17.gif" width=200> |
| <h3>Corgi in the washing machine</h3><p>You will learn mathematical ideas by immersion into the mathematical process, performing experiments, seeing the connections, and seeing just how much fun math can be.</p> | <img src="https://user-images.githubusercontent.com/6933510/136203450-f1d38de6-f43c-4bfc-a987-f954e7a9da2e.png" alt="An image of prof. Philip the Corgi, but the whole image is swirled and twisted using a mathematical transformation. Overlaying grid lines are also twisted, showing the non-linearity of the transformation." width=200> |
| <h3>Revolutionary interactivity</h3><p>Our course material is built using real code, and instead of a book, we have a series of interactive <em>notebooks</em>. <strong>On our website, you can play with sliders, buttons and images to interact with our simulations.</strong> You can even go further, and modify and run any code on our website!</p> |  <img src="https://user-images.githubusercontent.com/6933510/136196607-16207911-53be-4abb-b90e-d46c946e6aaf.gif" alt="An interactive lecture about the Newton method. A parabolic function is graphed, and we use sliders to control the number of iterations of the Newton method. Each iteration shows a tangent, demonstrating the algorithm." width=200> |
| <h3>Learning Julia</h3> <p>In literature it’s not enough to just know the technicalities of grammar. In music it’s not enough to learn the scales. The goal is to communicate experiences and emotions. For a computer scientist, it’s not enough to write a working program, the program should be <strong>written with beautiful high level abstractions that speak to your audience</strong>. This class will show you how.</p> | <img src="https://user-images.githubusercontent.com/6933510/136203632-29ce0a96-5a34-46ad-a996-de55b3bcd380.png" alt="A snippet of Julia code defining a new type called Sphere, with fields 'position', 'radius' and 'index of refration'." width=200> |

> # Check out our interactive lecture material on [computationalthinking.mit.edu](https://computationalthinking.mit.edu)!

Fall 2026 course page, under construction.

- **Instructor:** Alan Edelman
- **Cross-listed as:** 1.C25/6.C25/12.C25/16.C25/18.C25/22.C25
- **Time:** Mondays and Wednesdays, 2:30 PM to 4:00 PM
- **Room:** 45-102
- **MIT listing:** [Department of Mathematics course list](https://math.mit.edu/academics/classes.html)

## Teaching Experiment

We are working with two core beliefs:

1. Humans like to learn, at least when it is not too stressful.
2. LLMs can help us leapfrog our learning.

We will use LLMs to learn something beyond our prerequisites. Perhaps some of you will learn general relativity, a sophisticated climate model, Lie algebra, or how a car does regenerative braking, but the key requirements are:

1. The material is something you conventionally would not have the background for, and you are on the honor system here.
2. You learn it, create a Julia notebook (LLMs allowed!), and teach it to all of us, seminar style.

For the rest of the class, we want you engaged and asking questions.

For a current example of this approach, see the [Navier–Stokes in the news Pluto notebook](notebooks/navier_stokes_news.jl).

## Grading

Projects may be completed individually or in small groups, with each student responsible for understanding and presenting their part.

- **Homework:** 25%
- **Two class presentations:** 25%
- **Class participation and questions:** 15%
- **Final Project Notebook:** 35%

## Homework 1

[Homework 1: Getting Started and Multiple Dispatch](homeworks/hw1-2026.jl) was released Monday, September 14, 2026 and is due Monday, September 21, 2026 at 11:59pm Eastern time. A [readable static HTML version](https://mitmath.github.io/JuliaComputation/homeworks/hw1-2026.html) will be generated automatically.

This assignment combines the setup and introductory Julia exercises from the former HW0 with the types and multiple-dispatch exercises from the former HW1.

## Homework 2

[Homework 2: Choose a reach project](homeworks/hw2-2026.jl) is the first step toward the final project. Choose an ambitious topic, explain why it is a reach for you, begin asking questions and learning, and create a first Julia notebook with an interactive element when appropriate. LLMs are allowed, but students may also work without them. This assignment will be refined as the projects develop. A [readable static HTML version](https://mitmath.github.io/JuliaComputation/homeworks/hw2-2026.html) will be generated automatically.

The first homework gets everyone set up and introduces the Julia ideas needed for the projects later in the semester. The project proposal will follow separately.

## Homework 3

[Homework 3: Automatic Differentiation](homeworks/hw3-2026.jl) introduces dual
numbers, forward- and reverse-mode differentiation, and Jacobians. It is due
**Monday, October 19, 2026 at 11:59 PM EDT**. A [readable static HTML
version](https://mitmath.github.io/JuliaComputation/homeworks/hw3-2026.html)
will be generated automatically.

## Homework 4

[Homework 4: How Are We Learning?](https://mitmath.github.io/JuliaComputation/homeworks/hw4-2026.html) asks you to reflect honestly on how the course is working, investigate one gap in your understanding, and propose concrete improvements to the course and your own learning. It is due **Monday, November 2, 2026 at 11:59 PM EST**.

## Homework 5

[Homework 5: Understanding Something Deeply](https://mitmath.github.io/JuliaComputation/homeworks/hw5-2026.html) builds on Homework 4: choose one part of your presentation to explain deeply and make a serious start. This prepares you for a **10–12 minute end-of-semester presentation, with additional time for questions**. The homework is due **Monday, November 23, 2026 at 11:59 PM EST**.

## Calendar

Dates follow the [MIT Registrar calendar](https://registrar.mit.edu/calendar/current-key-dates).

Student talks from **October 13–November 9** are first presentations. Talks from **November 23–December 7** are final project presentations. [Browse the final project notebooks](#final-project-notebooks).

| # | Day | Date | Lecturer | Note |
|---|---|---|---|---|
| 1 | W | Sep 9 | Edelman |  |
| 2 | M | Sep 14 | Edelman | Julia and Navier-Stokes |
| 3 | W | Sep 16 | Edelman | Julia speed, random variables as types |
| 4 | M | Sep 21 | Urschel | John Urschel on floating point formats |
| 5 | W | Sep 23 | Edelman | Automatic differentiation |
| 6 | M | Sep 28 | Edelman | Reverse mode automatic differentiation |
| 7 | W | Sep 30 | John Urschel | Ranking teams with linear algebra |
| 8 | M | Oct 5 | Edelman | Applied math in the age of AI and TOP500 supercomputers |
| 9 | W | Oct 7 | Edelman |  |
|  | M | Oct 12 |  | Indigenous Peoples Day - holiday |
| 10 | T | Oct 13 | Maxwell Zhou | [The Hodgkin–Huxley model and Evans function](notebooks/presentation_1.jl); Monday schedule of classes |
| 10 | T | Oct 13 | Laura Lerebours |  |
| 11 | W | Oct 14 | Michelle Chen | [Finding Invisible Planets with Gravity](notebooks/finding_invisible_planets.jl) |
| 11 | W | Oct 14 | Logan Reich | [General Circulation Models](notebooks/GCM_presentation_v2_fixed.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/GCM_presentation_v2_fixed.html)) |
| 12 | M | Oct 19 | Kathleen Zhang, Krishna Parvataneni | [Stochastic Volatility: Black–Scholes, Heston, and Rough Bergomi](notebooks/options-pricing-lecture.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/options-pricing-lecture.html)) |
| 12 | M | Oct 19 | Favio Lesnjak | [Kepler: Harmony to Chaos](notebooks/Favio_project.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/Favio_project.html)) |
| 13 | W | Oct 21 | Thomas Shoales | [Burst Altitude Effect on Radioactive Deposition](notebooks/fallout_by_height.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/fallout_by_height.html)) |
| 14 | M | Oct 26 | Mary Feliz, Drew Hussar | [The Phase Problem in Crystallography](notebooks/Phase_Problem.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/Phase_Problem.html)) |
| 14 | M | Oct 26 | Rochelle Griffith | [How a balanced ocean makes eddies](notebooks/Ocean_Eddies_Presentation.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/Ocean_Eddies_Presentation.html)) |
| 15 | W | Oct 28 | Jhanny Jimenez | [How many GPUs should I rent? — Queueing theory](notebooks/queueing-talk.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/queueing-talk.html)) |
| 15 | W | Oct 28 | Yusef Hosein, Lexcea King | [Is That My Hand? — Bayesian Causal Inference in Human Body](notebooks/is_that_my_hand.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/is_that_my_hand.html)) |
| 16 | M | Nov 2 | An Dinh | [TCP Congestion Control](notebooks/TCP_Congestion_Control.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/TCP_Congestion_Control.html)) |
| 16 | M | Nov 2 | Maximo Del Pino | [Why Creditors Accept Less](notebooks/Why_Creditors_Accept_Less.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/Why_Creditors_Accept_Less.html)) |
| 17 | W | Nov 4 | Jon Ebataleye | [Echo State Networks](notebooks/echo_state_networks.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/echo_state_networks.html)) |
| 17 | W | Nov 4 | Nathan Zhu | [Ball Trajectories in Baseball](notebooks/baseball.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/baseball.html)) |
| 18 | M | Nov 9 | Angelina Ning | [Infectious Disease Models](notebooks/infectious_disease_models.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/infectious_disease_models.html)) |
|  | W | Nov 11 |  | Veterans Day - holiday |
| 19 | M | Nov 16 | Raffaele Ferrari | [Introduction to atmospheric radiation budget](notebooks/radiative_balance.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/radiative_balance.html)); [radiation code and tutorial](#november-16-atmospheric-radiation--raffaele-ferrari) |
| 20 | W | Nov 18 | Raffaele Ferrari | [Introduction to atmospheric dynamics using Oceananigans](#november-18-atmospheric-dynamics-and-climate-science-notebooks) |
| 21 | M | Nov 23 | Mary Feliz, Drew Hussar | [How phase gives an image its shape](notebooks/phase_image_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/phase_image_final.html)) |
| 21 | M | Nov 23 | Maxwell Zhou | [The Hodgkin–Huxley equations](notebooks/maxwell_final/Presentation_2_FINAL.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/maxwell_final/Presentation_2_FINAL.html)) ([notebook and media ZIP](notebooks/maxwell_final.zip)) |
| 21 | M | Nov 23 |  | Open presentation slot |
|  | W | Nov 25 |  | Class canceled for Thanksgiving |
| 22 | M | Nov 30 | Thomas Shoales | [Random Walks and Diffusion](notebooks/random_walk_diffusion_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/random_walk_diffusion_final.html)) |
| 22 | M | Nov 30 | Maximo Del Pino | [When Uncertainty Stops Helping: MLB Opt-Out Clauses](notebooks/mlb_opt_out_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/mlb_opt_out_final.html)) |
| 22 | M | Nov 30 | Logan Reich | [Explanation of Ice-Albedo Feedback Loop](notebooks/ice_albedo_feedback.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/ice_albedo_feedback.html)) |
| 22 | M | Nov 30 | An Dinh | [Beyond TCP: Why do we need different internet protocols?](notebooks/beyond_tcp_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/beyond_tcp_final.html)) |
| 23 | W | Dec 2 | Krishna Parvataneni | [Correlation in Heston and rough Bergomi](notebooks/when_weighting_changes_correlation_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/when_weighting_changes_correlation_final.html)) |
| 23 | W | Dec 2 | Kathleen Zhang | [Simulating Rough Volatility](notebooks/rough_volatility_simulation_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/rough_volatility_simulation_final.html)) |
| 23 | W | Dec 2 | Nathan Zhu | [The Physics of Pitching: Magnus Force and Spin](notebooks/baseball_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/baseball_final.html)) |
| 23 | W | Dec 2 | Lexcea King, Yusef Hosein | [Is That My Hand? Part 2](notebooks/is_that_my_hand_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/is_that_my_hand_final.html)) |
| 24 | M | Dec 7 | Jon Ebataleye, Jhanny Jimenez | [Where Does an Echo State Network Keep Its Memory?](notebooks/esn_memory_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/esn_memory_final.html)) |
| 24 | M | Dec 7 | Michelle Chen | [Why does a distant star suddenly get brighter?](notebooks/star_brightening_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/star_brightening_final.html)) |
| 24 | M | Dec 7 | Rochelle Griffith | [Ocean field notes: when do two eddies become one?](notebooks/eddy_merger_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/eddy_merger_final.html)) |
| 24 | M | Dec 7 | Angelina Ning | [Modeling the Transmission of HIV](notebooks/modeling_hiv.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/modeling_hiv.html)) |
| 24 | M | Dec 7 | Favio Lesnjak | [Kepler: Harmony to Chaos — revised presentation](notebooks/Favio_project_final.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/Favio_project_final.html)) |
| 25 | W | Dec 9 |  | Class party |

## Final project notebooks

Read the completed presentations below as static HTML snapshots with rendered results. Download the Julia source to run a notebook and change its parameters. Joint presentations are listed together.

| Student(s) | Final project — static HTML | Julia source |
|---|---|---|
| Mary Feliz, Drew Hussar | [How phase gives an image its shape](https://mitmath.github.io/JuliaComputation/notebooks/phase_image_final.html) | [Julia source](notebooks/phase_image_final.jl) |
| Maxwell Zhou | [The Hodgkin–Huxley equations](https://mitmath.github.io/JuliaComputation/notebooks/maxwell_final/Presentation_2_FINAL.html) | [Julia source](notebooks/maxwell_final/Presentation_2_FINAL.jl) |
| Thomas Shoales | [Random Walks and Diffusion](https://mitmath.github.io/JuliaComputation/notebooks/random_walk_diffusion_final.html) | [Julia source](notebooks/random_walk_diffusion_final.jl) |
| Maximo Del Pino | [When Uncertainty Stops Helping: MLB Opt-Out Clauses](https://mitmath.github.io/JuliaComputation/notebooks/mlb_opt_out_final.html) | [Julia source](notebooks/mlb_opt_out_final.jl) |
| Logan Reich | [Explanation of Ice-Albedo Feedback Loop](https://mitmath.github.io/JuliaComputation/notebooks/ice_albedo_feedback.html) | [Julia source](notebooks/ice_albedo_feedback.jl) |
| An Dinh | [Beyond TCP: Why do we need different internet protocols?](https://mitmath.github.io/JuliaComputation/notebooks/beyond_tcp_final.html) | [Julia source](notebooks/beyond_tcp_final.jl) |
| Krishna Parvataneni | [Correlation in Heston and rough Bergomi](https://mitmath.github.io/JuliaComputation/notebooks/when_weighting_changes_correlation_final.html) | [Julia source](notebooks/when_weighting_changes_correlation_final.jl) |
| Kathleen Zhang | [Simulating Rough Volatility](https://mitmath.github.io/JuliaComputation/notebooks/rough_volatility_simulation_final.html) | [Julia source](notebooks/rough_volatility_simulation_final.jl) |
| Nathan Zhu | [The Physics of Pitching: Magnus Force and Spin](https://mitmath.github.io/JuliaComputation/notebooks/baseball_final.html) | [Julia source](notebooks/baseball_final.jl) |
| Lexcea King, Yusef Hosein | [Is That My Hand? Part 2](https://mitmath.github.io/JuliaComputation/notebooks/is_that_my_hand_final.html) | [Julia source](notebooks/is_that_my_hand_final.jl) |
| Jon Ebataleye, Jhanny Jimenez | [Where Does an Echo State Network Keep Its Memory?](https://mitmath.github.io/JuliaComputation/notebooks/esn_memory_final.html) | [Julia source](notebooks/esn_memory_final.jl) |
| Michelle Chen | [Why does a distant star suddenly get brighter?](https://mitmath.github.io/JuliaComputation/notebooks/star_brightening_final.html) | [Julia source](notebooks/star_brightening_final.jl) |
| Rochelle Griffith | [Ocean field notes: when do two eddies become one?](https://mitmath.github.io/JuliaComputation/notebooks/eddy_merger_final.html) | [Julia source](notebooks/eddy_merger_final.jl) |
| Angelina Ning | [Modeling the Transmission of HIV](https://mitmath.github.io/JuliaComputation/notebooks/modeling_hiv.html) | [Julia source](notebooks/modeling_hiv.jl) |
| Favio Lesnjak | [Kepler: Harmony to Chaos — revised presentation](https://mitmath.github.io/JuliaComputation/notebooks/Favio_project_final.html) | [Julia source](notebooks/Favio_project_final.jl) |

## Lecture 1: Communicate with Computation

- **Slides:** [Introduction to class](https://docs.google.com/presentation/d/1nynXHjTxmgrZgcAz5Uq6Rrjeswi8DGIgRjElQuVki4A/edit?usp=sharing)
- **Notebooks:** [Intro to Julia](https://gdalle.github.io/IntroJulia/), [Julia tutorial](notebooks/0_julia_tutorial.jl), [Hyperbolic Corgi](notebooks/1_hyperbolic_corgi.jl), [Images](notebooks/1_images.jl), and [Abstraction](notebooks/1_abstraction.jl)

## Lecture 2: Julia and Navier-Stokes

- **Claude session:** [Navier–Stokes discussion](https://claude.ai/share/c1d24436-7e4b-4501-86ec-ec1e4b26ac55)
- **Julia tutorial:** [Jeremiah's Nice C25 Tutorial](notebooks/0_julia_tutorial.jl)
- **Notebook:** [Navier–Stokes in the news](notebooks/navier_stokes_news.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/navier_stokes_news.html))

## Lecture 3: Julia speed, random variables as types

- **Notes:** [Random Variables as Types](notebooks/7_ptypes.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/7_ptypes.html)), [Julia Is Fast](<notebooks/3_Julia is fast.ipynb>)

## Lecture 4: John Urschel on floating point formats

## Lecture 5: Automatic differentiation

- **Notebooks:** [Julia Is Fast](<notebooks/3_Julia is fast.ipynb>), [Automatic Differentiation](notebooks/AutoDiff_lecture5.ipynb)

## Lecture 6: Reverse mode automatic differentiation

- **Notebook:** [Reverse Mode AutoDiff](https://simeon.schaub.rocks/ReverseModePluto/notebook.html)

## Lecture 7: Ranking teams with linear algebra

- **Notebook:** [Ranking College Football Teams](notebooks/rankingteams.jl)

This notebook expects accompanying `team_data.csv` and `game_data.csv` files.

## Lecture 8: Applied math in the age of AI and TOP500 supercomputers

- [TOP500 supercomputer rankings](https://top500.org/)

## October 14: General Circulation Models — Logan Reich

- **Pluto notebook:** [General Circulation Models — from radiative balance to a coupled Earth system](notebooks/GCM_presentation_v2_fixed.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/GCM_presentation_v2_fixed.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## October 19: Option pricing — Kathleen Zhang and Krishna Parvataneni

- **Pluto notebook:** [Option pricing: from Black–Scholes to rough volatility](notebooks/options-pricing-lecture.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/options-pricing-lecture.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## October 19: Kepler: Harmony to Chaos — Favio Lesnjak

- **Pluto notebook:** [Kepler: Harmony to Chaos](notebooks/Favio_project.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/Favio_project.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## October 21: Fallout by Height — Thomas Shoales

- **Pluto notebook:** [Fallout by Height: How burst altitude controls radioactive deposition](notebooks/fallout_by_height.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/fallout_by_height.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.
- **Images:** Keep [hiroshima.jpg](notebooks/hiroshima.jpg) and [bravo_map.jpg](notebooks/bravo_map.jpg) in the same folder as the notebook when running it locally.

## October 26: The Phase Problem in Crystallography — Mary Feliz and Drew Hussar

- **Pluto notebook:** [The Phase Problem in Crystallography](notebooks/Phase_Problem.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/Phase_Problem.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.
- **Illustration:** Keep [phase_problem_crystallography.png](notebooks/phase_problem_crystallography.png) in the same folder as the notebook when running it locally. Illustration by [explorebiology / XBio](https://commons.wikimedia.org/wiki/File:XBio_illustration_%E2%80%93_X-ray_Crystallography.png), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), unchanged.

## October 26: How a balanced ocean makes eddies — Rochelle Griffith

- **Pluto notebook:** [How a balanced ocean makes eddies](notebooks/Ocean_Eddies_Presentation.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/Ocean_Eddies_Presentation.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## October 28: How many GPUs should I rent? — Jhanny Jimenez

- **Pluto notebook:** [How many GPUs should I rent? — A crash course in queueing theory](notebooks/queueing-talk.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/queueing-talk.html). This snapshot includes the checkpoint answers and model comparison curves; open the Pluto notebook in Julia to change controls and rerun the simulations.

## October 28: Is That My Hand? — Yusef Hosein and Lexcea King

- **Pluto notebook:** [Is That My Hand? — Bayesian Causal Inference in Human Body](notebooks/is_that_my_hand.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/is_that_my_hand.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## November 2: TCP Congestion Control — An Dinh

- **Pluto notebook:** [TCP Congestion Control](notebooks/TCP_Congestion_Control.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/TCP_Congestion_Control.html). This snapshot uses the default parameter values; open the Pluto notebook in Julia to change sliders and rerun the models.

## November 2: Why Creditors Accept Less — Maximo Del Pino

- **Pluto notebook:** [Why Creditors Accept Less — A stochastic model of corporate debt restructuring](notebooks/Why_Creditors_Accept_Less.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/Why_Creditors_Accept_Less.html). This is Maximo’s saved snapshot; open the Pluto notebook in Julia to change controls and rerun the simulations.

## November 4: Ball Trajectories in Baseball — Nathan Zhu

- **Pluto notebook:** [Ball Trajectories in Baseball](notebooks/baseball.jl)
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/baseball.html). Open the Pluto notebook in Julia to rerun the calculations.
- **Demo video:** The introductory video was not supplied. If available, place `baseball_demo.mp4` beside the notebook to include it.

## November 16: Atmospheric radiation — Raffaele Ferrari

- **Class notebook:** [Introduction to atmospheric radiation budget](notebooks/radiative_balance.jl) ([static HTML](https://mitmath.github.io/JuliaComputation/notebooks/radiative_balance.html)).
- **Radiation code:** [RRTMGP.jl](https://github.com/CliMA/RRTMGP.jl).
- **Tutorial:** [Manabe radiative-convective equilibrium](https://clima.github.io/RRTMGP.jl/stable/tutorials/manabe_rce/) ([Julia source](https://github.com/CliMA/RRTMGP.jl/blob/main/docs/tutorials/manabe_rce.jl)).
- **Background:** [A Nobel-winning calculation, runnable in minutes: RRTMGP.jl](https://clima.caltech.edu/2026/08/19/a-nobel-winning-calculation-runnable-in-minutes-rrtmgp-jl/).

## November 18: Atmospheric dynamics and climate science notebooks

Climate science materials shared by Xin Kai Lee:

- **Notebook collection:** [ComputationalThinkingforClimate.jl](https://github.com/NumericalEarth/ComputationalThinkingforClimate.jl).
- **Numerical fluid dynamics:** [numerical_fluid_dynamics.jl](https://github.com/NumericalEarth/ComputationalThinkingforClimate.jl/blob/main/numerical_fluid_dynamics.jl).
- **Oceananigans near-global demo:** [oceananigans_near_global_demo.jl](https://github.com/NumericalEarth/ComputationalThinkingforClimate.jl/blob/main/oceananigans_near_global_demo.jl).

## November 23: How phase gives an image its shape — Mary Feliz and Drew Hussar

- **Second-presentation notebook:** [How phase gives an image its shape](notebooks/phase_image_final.jl).
- **Static HTML:** [Read the notebook with rendered results](https://mitmath.github.io/JuliaComputation/notebooks/phase_image_final.html). This is Mary and Drew's submitted snapshot; open the Pluto notebook in Julia to change controls and rerun the calculations.

## November 30: Beyond TCP — An Dinh

- **Second-presentation notebook:** [Beyond TCP: Why do we need different internet protocols?](notebooks/beyond_tcp_final.jl).

## Previous Offering

- [Fall 2024](https://github.com/mitmath/JuliaComputation/tree/Fall24)
