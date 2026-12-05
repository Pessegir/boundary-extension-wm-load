# Boundary extension under working-memory load

Experiment and analysis code for a study on **boundary extension**: the
tendency to remember a scene as if more of its surroundings had been visible
than actually were. The study asks whether this memory error depends on
working-memory resources at the moment of retrieval.

> **Status: study in progress, not yet published.** This repository shares the
> experimental design code, the analysis script and **one participant's data
> as a demo**. The full data set will be released with the paper. Stay tuned
> for updates.

## Experimental design

1. **Encoding.** Participants learn 12 scenes per block. A saturation-adjustment
   task keeps attention on the images.
2. **Test.** Each trial starts with a visual working-memory load of **0, 2 or 4
   coloured squares**. While holding the load, participants **crop a wider view
   of the scene back to the boundaries they remember** (the boundary-scaling
   task). A **change-detection** probe then checks that the load was held.
3. **Individual differences.** A mental rotation test (MRT) and the Vividness of
   Visual Imagery Questionnaire (VVIQ).
4. **Surprise test.** A final "closer / farther" judgement of each scene.

## Repository layout

```
experiment/      MATLAB / Psychtoolbox-3 task code (entry point: main_code.m)
preprocessing/   data_wrangling.m: per-participant .mat files -> long-format CSVs
analysis/        be_analysis.R: the full analysis (cleaning, exclusions, mixed models)
data/            one participant's de-identified data, as a demo
```

## Stimulus images are not included, so the experiment will not run as-is

The scene photographs, the mental-rotation test items and the surprise-test
example image are **not part of this repository**. Their redistribution rights
are unclear. The experiment code is here so the design and procedure can be
read exactly, but **it will not run until the images are added**:

| folder / file | what it should contain |
|---|---|
| `experiment/Image/` | the scene photographs (`.jpg`) |
| `experiment/MRT_images/` | the MRT items, `1.png` … `26.png` |
| `experiment/surpriseTest_example.png` | the example shown before the surprise test |

With the images in place, run `stimulusSet.m` once to build the scaled stimulus
set, then `main_code.m`. Requires MATLAB and
[Psychtoolbox-3](http://psychtoolbox.org/).

## Data: one participant, as a demo

`data/` holds the five files the analysis reads, **restricted to one
participant** (ID 1). They show the exact format the experiment produces:

| file | contents |
|---|---|
| `all_scaling_data.csv` | test trials: load set size, change-detection response and RT, studied vs reported scale |
| `all_saturation_data.csv` | encoding-phase saturation-adjustment trials |
| `all_surp_data.csv` | surprise closer/farther judgements |
| `all_mrt_data.csv` | mental rotation test responses |
| `all_vviq_data.csv` | VVIQ item ratings |

No demographic or identifying information is included. Because this is a single
participant, `analysis/be_analysis.R` can show the data pipeline but cannot fit
the group-level models. Those need the full data set, which will follow
publication.

## Analysis

```sh
cd analysis
BE_RUN_BAYES=FALSE Rscript be_analysis.R    # skip the Bayesian (brms) models
```

All exclusion thresholds are in one `CFG` list near the top of the script. The
main analyses model the log ratio of reported to studied scale with linear mixed
models (`lme4`). Bayesian equivalents (`brms`) and equivalence tests
(`bayestestR`) are optional.

**R packages:** dplyr, tidyr, ggplot2, lme4, lmerTest, emmeans, performance,
broom, sjPlot, car, moments, gridExtra, knitr. Optional: brms, bayestestR,
parameters, effectsize.

## License

Code: [MIT](LICENSE). Demo data: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
`experiment/Run_ChangeDetection.m` is adapted from Kirsten Adam's colour
change-detection task (see `experiment/README_change_detection.md`) and remains
under its original author's terms.

## Author

Nurullah Ertaş, Sabancı University.
