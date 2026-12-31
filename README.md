# Retail Store Digital Twin

**An hour-by-hour simulation of a neighbourhood store, built in MATLAB, to test business decisions before spending real money.**

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=DurgeshwariPatil/retail-digital-twin&file=main.m)

![Dashboard](results/dashboard.png)

![Profit landscape](results/profit_landscape.gif)

## The business question

A store manager has three ideas to earn more:

1. Put one extra person on the checkout during the two daily rushes.
2. Run a 15% weekend promotion on snacks.
3. Reorder stock earlier and in bigger batches.

Each idea has a cost, and the outcome depends on luck (how many customers show up). Instead of guessing, this project builds a **digital twin** of the store and tests every idea on hundreds of simulated quarters.

## What the twin simulates

```
Customers arrive  ->  checkout queue  ->  purchase  ->  inventory  ->  profit
(Poisson, hourly      (staff x service    (3 product    (reorder point,  (revenue - COGS - wages
 shape x weekday      rate; impatient     categories,   lead time)       - rent - holding - orders)
 x daily shock)       customers leave)    price elastic)
```

- **Footfall:** lunch and evening rushes, busier weekends, random day-to-day swings.
- **Queues:** capacity is people on duty times service rate. Part of the waiting line gives up every hour.
- **Demand:** three categories (Essentials, Snacks, Premium) with different margins and price sensitivity. A discount lifts both units sold and footfall.
- **Inventory:** reorder-point policy with a 2-day lead time. If the shelf is empty, the sale is lost.
- **Costs:** wages, rent, holding cost per unit per day, fixed cost per order.

## Scenarios

| Scenario | What changes |
|---|---|
| Baseline | 2 people all day, current reorder policy, no promotion |
| Rush-hour staffing | +1 person from 12-14h and 17-20h |
| Weekend snack promo | 15% off Snacks on Saturday and Sunday |
| Smarter reordering | Reorder points x1.4, order quantities x1.2 |
| All three combined | Everything above together |

## Results

Each scenario is simulated **500 times** over 90 days. All scenarios use the same random draws (common random numbers), so differences between scenarios come from the decision, not from luck.

| Scenario | Extra profit per quarter vs baseline |
|---|---:|
| Rush-hour staffing | **+INR 38k** |
| Weekend snack promo | **-INR 17k** |
| Smarter reordering | **+INR 29k** |
| All three combined | **+INR 93k** (bad-luck case, 5th percentile: +73k) |

### Key findings

- Weekend footfall is **49% higher** than on weekdays, so weekends are where the store breaks.
- In the baseline, queues drive away about **1,312 customers per quarter** (roughly 15 a day), and empty shelves cost about **INR 108k** of sales. Only 90.3% of arriving customers get served.
- **The promotion loses money on its own** (-17k per quarter): the extra customers meet long queues and empty shelves.
- **The levers work together.** Staffing, promo and reordering add up to about 50k separately, but deliver **93k combined**, and the combination beats the baseline in 100% of simulated quarters.

**Recommendation:** do not run the promotion in isolation. Fix capacity first (checkout and stock), then promote.

### The profit landscape

Instead of testing a few fixed ideas, `sweepProfit.m` runs a grid of simulations: 8 reorder policies x 7 promo depths, with rush-hour staffing on. The 3D surface shows profit for every combination, and the red marker is the best one.

- Profit **rises steeply** as the store reorders earlier, then **flattens** past roughly 1.6x the current reorder points: extra stock stops paying for itself.
- Promo depth has a **sweet spot at roughly 10%**. Deeper discounts give away margin faster than they add customers.
- The best point is about **INR 899k per quarter**, but near the top the surface is almost flat, so several settings are practically equivalent. Pick the cheaper one.

![One simulated quarter, day by day](results/quarter_in_motion.gif)

## How to run

**MATLAB Online (free):** click the badge above, open `main.m`, press **Run**. It takes about two minutes, inside the free tier's 15-minute continuous compute limit.

**Desktop MATLAB:** clone the repo, open `main.m`, press **Run**. Needs R2021a or newer. The simulation uses base MATLAB only. The GIF export uses `rgb2ind` from the Image Processing Toolbox.

**GNU Octave:** `main.m` runs the simulation and writes `results/summary.csv`, `results/summary.md` and `results/headlines.txt`. The dashboard, 3D landscape and GIFs need MATLAB.

### Make it your own

- Change the assumptions in `src/defaultParams.m` (traffic, prices, costs, stock policy).
- Add a scenario with one line in `src/defineScenarios.m`:
  ```matlab
  c{end+1} = makeScenario(P, 'Cheaper essentials', 'discount', [0.05 0 0], 'discountDays', 'all');
  ```
- Raise `nRuns` in `main.m` for smoother distributions.

## Project structure

```
retail-digital-twin/
├── main.m                  run everything
├── src/
│   ├── defaultParams.m     all assumptions in one place
│   ├── defineScenarios.m   the what-if decisions
│   ├── makeScenario.m      scenario builder with defaults
│   ├── simulateStore.m     the simulation engine (vectorised Monte Carlo)
│   ├── poissonDraw.m       Poisson sampler, no toolbox needed
│   ├── summarizeResults.m  paired comparison against the baseline
│   ├── pct.m               percentiles, no toolbox needed
│   ├── setTheme.m          one dark theme for every figure
│   ├── makeDashboard.m     six-panel dashboard
│   ├── sweepProfit.m       grid of simulations for the 3D landscape
│   ├── makeSurface.m       3D profit surface and rotating GIF
│   └── makeGif.m           animated quarter
└── results/                generated figures and tables
```

## Method notes

- **Monte Carlo:** profit depends on random footfall, so the output is a distribution, not one number. Percentile ranges show downside risk.
- **Common random numbers:** all scenarios reuse the same random stream, so the uplift is a paired difference with much less noise.
- **Vectorised engine:** all 500 runs advance together as columns, which keeps a full 5-scenario study to a few seconds.
- **No toolboxes in the model:** Poisson sampling, percentiles and kernel density are implemented in base MATLAB.

## Limitations

- Parameters are **illustrative, not measured**. The conclusions are only as good as the inputs, so calibrate with real sales data before acting on them.
- A single checkout queue, three product categories, no seasonality beyond the weekly cycle, no competitor reaction.
- Customers who leave the queue never return.

## Skills demonstrated

Monte Carlo simulation, queueing and inventory modelling, scenario analysis, experiment design (common random numbers), data visualisation, turning a model into a business recommendation.

