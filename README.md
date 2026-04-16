# Marketing A/B Testing Analysis

An end-to-end data analysis project examining the effectiveness of an online ad campaign using A/B testing methodology. The analysis combines SQL for data exploration and aggregation with Python for statistical testing and visualisation.

---

## Business context

A marketing company ran an A/B test to measure the impact of advertisements vs public service announcements (PSA) on product conversions. Users were randomly assigned to one of two groups:

- **Ad group** — saw the actual advertisement
- **PSA group** — saw a public service announcement in the same placement

**Two key business questions:**
1. Did the ad campaign drive a statistically significant lift in conversions?
2. How much of the conversion success can be directly attributed to the ads?

---

## Dataset

Source: [Marketing A/B Testing — Kaggle](https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing)

| Column | Description |
|--------|-------------|
| `user_id` | Unique user identifier |
| `test_group` | `ad` = saw advertisement, `psa` = saw public service announcement |
| `converted` | `True` if the user purchased the product |
| `total_ads` | Total number of ads seen by the user |
| `most_ads_day` | Day of the week with highest ad exposure |
| `most_ads_hour` | Hour of the day with highest ad exposure |

**588,101 users** · **14,843 total conversions** · **No missing values**

---

## Project structure

```
marketing-ab-testing/
│
├── data/                          ← not tracked in git (download from Kaggle)
│   └── marketing_AB.csv
│
├── sql/
│   └── analysis.sql               ← all SQL queries used in the analysis
│
├── notebooks/
│   └── ab_testing_analysis.ipynb  ← full analysis notebook
│
├── reports/                       ← exported charts
│   ├── 01_group_overview.png
│   ├── 02_ads_distribution.png
│   ├── 03_conversions_by_day.png
│   ├── 04_conversions_by_hour.png
│   ├── 05_segmentation_exposure.png
│   ├── 06_lift_by_day.png
│   └── 07_lift_by_hour.png
│
├── requirements.txt
└── README.md
```

---

## Tools & libraries

| Tool | Purpose |
|------|---------|
| Python 3 | Core analysis language |
| SQLite | Database engine |
| pandas | Data manipulation |
| numpy | Numerical operations |
| scipy | Chi-square statistical test |
| statsmodels | Confidence intervals, power analysis |
| pingouin | Statistical testing utilities |
| matplotlib / seaborn | Visualisation |
| Jupyter Notebook | Interactive analysis environment |
| SQL | Data extraction, aggregation, segmentation |

---

## Key findings

### Statistical results

| Metric | Value |
|--------|-------|
| Ad conversion rate | 2.55% |
| PSA conversion rate | 1.79% |
| Absolute lift | 0.77% |
| Relative lift | 43.09% |
| Chi-square statistic | 54.01 |
| P-value | < 0.0001 |
| Cohen's h | 0.053 (small effect) |
| 95% CI on difference | [0.59%, 0.94%] |
| Achieved statistical power | 100% |

The ad campaign drives a **statistically significant** lift in conversions (p < 0.0001). However, Cohen's h = 0.053 indicates a **small practical effect** — the result is statistically certain largely because of the very large sample size (the test used 101x more users than the minimum needed for 80% power).

### Business impact

| Metric | Value |
|--------|-------|
| Incremental conversions attributable to ads | 4,343 |
| Estimated revenue impact (at $50 AOV) | $217,150 |

### Segmentation highlights

- **Best day:** Tuesday delivers 110% relative lift — the ad group converts at more than double the PSA rate
- **Best time:** Morning slots (06:00–11:00) provide the most reliable lift at 68% relative lift
- **Exposure effect:** Heavy ad viewers (Q4, 27+ ads) convert at 8.3% vs 1.1% for light viewers — though this likely reflects user intent rather than pure ad effect

---

## Recommendations

- **Prioritise Tuesday and Monday** for future campaigns — strongest ad lift by day
- **Target morning slots (06:00–11:00)** for most reliable conversion lift
- **Right-size future tests** — only ~5,600 users per group needed to detect this effect at 80% power; current test was significantly over-resourced
- **Investigate high-exposure users** — the Q4 conversion spike warrants further analysis to separate ad effect from inherent user intent

---

## How to run

```bash
# 1. Clone the repo
git clone https://github.com/YOUR_USERNAME/marketing-ab-testing.git
cd marketing-ab-testing

# 2. Create and activate virtual environment
python3 -m venv venv
source venv/bin/activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Download the dataset from Kaggle and place in data/
#    https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing

# 5. Open the notebook
jupyter notebook notebooks/ab_testing_analysis.ipynb
```

---

## Notebook structure

| Section | Description |
|---------|-------------|
| 1. Data loading & validation | Load CSV into SQLite, schema validation, null checks |
| 2. Exploratory data analysis | Group overview, ad exposure distribution, breakdowns by day and hour |
| 3. Statistical testing | Chi-square test, effect size (Cohen's h), confidence intervals, power analysis |
| 4. Segmentation analysis | Lift by exposure quartile, day of week, and hour bucket |
| 5. Business metrics | Incremental conversions, estimated revenue impact |
| 6. Summary & recommendations | Key findings and actionable recommendations |