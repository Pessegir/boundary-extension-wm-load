# Boundary extension under working-memory load: analysis script
#
# Run from analysis/ :   Rscript be_analysis.R
# Reads the CSVs in ../data (override with the BE_DATA_DIR environment variable).
# Set BE_RUN_BAYES=FALSE to skip the Bayesian (brms) models.
#
# Note: this repository ships one participant's data as a demo. The
# group-level models need the full data set, which will be released when the
# study is published.

## ----setup, include=FALSE-----------------------------------------------------
knitr::opts_chunk$set(
  echo = TRUE, 
  message = FALSE, 
  warning = FALSE,
  fig.width = 10,
  fig.height = 7,
  fig.align = "center"
)

libs <- c("Matrix", "dplyr", "ggplot2", "lme4", "broom", "tidyr", "gridExtra", 
          "lmerTest", "performance", "sjPlot", "knitr", "emmeans", "car", "moments")
lapply(libs, library, character.only = TRUE)

optional_libs <- c("bayestestR", "parameters", "effectsize", "brms")
have <- vapply(optional_libs, requireNamespace, logical(1), quietly = TRUE)
invisible(lapply(optional_libs[have], library, character.only = TRUE))
if (any(!have)) message("Not installed, related sections will be skipped: ",
                        paste(optional_libs[!have], collapse = ", "))

RUN_BAYES <- isTRUE(as.logical(Sys.getenv("BE_RUN_BAYES", "TRUE"))) && all(have)

OUT_DIR <- "output"
dir.create(OUT_DIR, showWarnings = FALSE)
BRMS_DIR <- file.path(OUT_DIR, "brms_cache")
dir.create(BRMS_DIR, showWarnings = FALSE)

## -----------------------------------------------------------------------------
remove_outliers_vc <- function(data) {
  df <- data %>%
    group_by(ID, cd_setSize) %>%
    mutate(
      mean_scale_deviationRate = mean(scale_deviationRate, na.rm = TRUE),
      sd_scale_deviationRate = sd(scale_deviationRate, na.rm = TRUE),
      z_score = (scale_deviationRate - mean_scale_deviationRate) / sd_scale_deviationRate
    ) %>%
    filter(abs(z_score) <= 2.5) %>%  # Remove outliers
    select(-mean_scale_deviationRate, -sd_scale_deviationRate, -z_score)  # Remove extra columns
  
  return(df)
}

compare_distributions <- function(data, 
                                   cols_to_compare, 
                                   col_labels = NULL,
                                   main_title = "Distribution Comparison") {
  
  require(ggplot2)
  require(dplyr)
  require(tidyr)
  require(gridExtra)
  
  if (is.null(col_labels)) {
    col_labels <- cols_to_compare
  }
  
  if (length(col_labels) != length(cols_to_compare)) {
    stop("Number of labels must match number of columns")
  }
  
  plot_data_list <- list()
  
  for (i in seq_along(cols_to_compare)) {
    plot_data_list[[i]] <- data %>%
      ungroup() %>%
      select(value = all_of(cols_to_compare[i])) %>%
      filter(!is.na(value), is.finite(value)) %>%  # Remove NA and Inf
      mutate(distribution = col_labels[i])
  }
  
  plot_data <- bind_rows(plot_data_list)
  
  summary_stats <- plot_data %>%
    group_by(distribution) %>%
    summarise(
      n = n(),
      mean = mean(value, na.rm = TRUE),
      sd = sd(value, na.rm = TRUE),
      median = median(value, na.rm = TRUE),
      min = min(value, na.rm = TRUE),
      max = max(value, na.rm = TRUE),
      Q1 = quantile(value, 0.25, na.rm = TRUE),
      Q3 = quantile(value, 0.75, na.rm = TRUE),
      skewness = moments::skewness(value, na.rm = TRUE),
      kurtosis = moments::kurtosis(value, na.rm = TRUE)
    )
  
  cat("\n=== DISTRIBUTION COMPARISON ===\n\n")
  print(summary_stats, n = Inf)
  
  cat("\n=== NORMALITY TESTS (Shapiro-Wilk) ===\n")
  for (dist in unique(plot_data$distribution)) {
    dist_data <- plot_data %>% filter(distribution == dist) %>% pull(value)
    
    if (length(dist_data) <= 5000) {
      sw_test <- shapiro.test(dist_data)
      cat(sprintf("%s: W = %.4f, p-value = %.4e %s\n", 
                  dist, sw_test$statistic, sw_test$p.value,
                  ifelse(sw_test$p.value > 0.05, "(NORMAL)", "(NOT NORMAL)")))
    } else {
      cat(sprintf("%s: Sample too large for Shapiro-Wilk (n = %d)\n", 
                  dist, length(dist_data)))
    }
  }
  
  n_dists <- length(unique(plot_data$distribution))
  colors <- c("coral", "steelblue", "forestgreen", "purple", "orange", "brown")[1:n_dists]
  
  p1 <- ggplot(plot_data, aes(x = value, fill = distribution)) +
    geom_histogram(aes(y = after_stat(density)), 
                   bins = 50, alpha = 0.5, position = "identity") +
    geom_density(aes(color = distribution), linewidth = 1, fill = NA) +
    scale_fill_manual(values = colors) +
    scale_color_manual(values = colors) +
    labs(title = main_title,
         x = "Value", 
         y = "Density") +
    theme_classic() +
    theme(legend.position = "bottom",
          legend.title = element_blank(),
          plot.title = element_text(face = "bold", size = 12))
  
  p2 <- ggplot(plot_data, aes(x = value)) +
    geom_histogram(aes(y = after_stat(density)), 
                   bins = 50, fill = "grey80", color = "grey50") +
    geom_density(color = "#003366", linewidth = 1) +
    facet_wrap(~distribution, scales = "free", ncol = 1) +
    labs(title = "Separate Density Plots",
         subtitle = "Which blue curve looks most like a bell?",
         x = "Value", 
         y = "Density") +
    theme_classic() +
    theme(strip.text = element_text(face = "bold", size = 11))
  
  p3 <- ggplot(plot_data, aes(x = distribution, y = value, fill = distribution)) +
    geom_boxplot(alpha = 0.6, outlier.alpha = 0.3) +
    scale_fill_manual(values = colors) +
    labs(title = "Box Plot Comparison",
         x = "", 
         y = "Value") +
    theme_classic() +
    theme(legend.position = "none",
          plot.title = element_text(face = "bold", size = 12),
          axis.text.x = element_text(angle = 45, hjust = 1))
  
  p4 <- ggplot(plot_data, aes(sample = value, color = distribution)) +
    stat_qq() +
    stat_qq_line() +
    scale_color_manual(values = colors) +
    facet_wrap(~distribution, scales = "free") +
    labs(title = "Q-Q Plots vs Normal Distribution",
         subtitle = "Points on line = normal distribution",
         x = "Theoretical Quantiles",
         y = "Sample Quantiles") +
    theme_classic() +
    theme(legend.position = "none",
          plot.title = element_text(face = "bold", size = 12),
          strip.text = element_text(face = "bold", size = 10))
  
  grid.arrange(p1, p2, p3, p4, ncol = 2, nrow = 2)
  
  invisible(summary_stats)
}

## -----------------------------------------------------------------------------
DATA_DIR <- Sys.getenv("BE_DATA_DIR", unset = "../data")
stopifnot(dir.exists(DATA_DIR))

rd <- function(f) read.csv(file.path(DATA_DIR, f))

df_sat  <- rd('all_saturation_data.csv')
df_sca  <- rd('all_scaling_data.csv')
df_surp <- rd('all_surp_data.csv')
df_mrt  <- rd('all_mrt_data.csv')
df_vviq <- rd('all_vviq_data.csv')

## -----------------------------------------------------------------------------
CFG <- list(
  cd_rt_min        = 0.25,  # anticipatory CD responses (s)
  cd_rt_deadline   = 3.00,  # (code) runCD_encoding.m  prefs.testDuration = 3
  sca_deadline     = 6.00,  # (code) ExperimentalPhase.m  scaling_duration = 6
  resp_scale_min   = 1.00,  # (code) ExperimentalPhase.m  createTextures_scaling minScale
  resp_scale_max   = 1.50,  # (code) ExperimentalPhase.m  createTextures_scaling maxScale
  enc_scale_min    = 1.00,  # (code) stimulusSet.m  minScale
  enc_scale_max    = 1.60,  # (code) stimulusSet.m  maxScale
  iqr_mult         = 2.50,  # per-participant IQR fence on scale_response
  near_one_lo      = 0.95,  # "fit-to-frame" response window, lower
  near_one_hi      = 1.02,  # "fit-to-frame" response window, upper
  near_one_thresh  = 0.50,  # >50% of trials in that window -> non-compliant

  exclude_ids      = c()
)

PRIMARY_REACHABLE_ONLY <- FALSE

excl_log <- data.frame(step = character(), n_trials = integer(),
                       n_removed = integer(), pct_removed = numeric())
log_step <- function(d, label) {
  prev <- if (nrow(excl_log) == 0) NA_integer_ else excl_log$n_trials[nrow(excl_log)]
  rem  <- if (is.na(prev)) 0L else prev - nrow(d)
  excl_log <<- rbind(excl_log, data.frame(
    step = label, n_trials = nrow(d), n_removed = rem,
    pct_removed = if (is.na(prev) || prev == 0) 0 else round(100 * rem / prev, 2)))
  d
}

## -----------------------------------------------------------------------------
df_sca <- df_sca %>%
  mutate(
    cd_accuracy = ifelse(is.nan(cd_accuracy), NA, cd_accuracy),
    cd_RT       = ifelse(is.nan(cd_RT),       NA, cd_RT),

    sca_timeout = is.na(scale_accuracy),

    cd_timeout = !is.na(cd_RT) & cd_RT >= CFG$cd_rt_deadline,

    target_reachable = scale_targetScale <= CFG$resp_scale_max,

    retrieval_rep = factor(
      case_when(trial <= 12 ~ "rep1", trial <= 24 ~ "rep2", TRUE ~ "rep3"),
      levels = c("rep1", "rep2", "rep3"), ordered = FALSE
    ),

    deviation_diff       = scale_deviationRate,
    scale_deviationRate  = deviation_diff / scale_targetScale,

    log_ratio            = log(scale_response) - log(scale_targetScale),
    log_target           = log(scale_targetScale)
  ) %>%
  select(-scale_accuracy) %>%
  relocate(retrieval_rep, .before = 3)

log_step(df_sca, "raw trials")

if (length(CFG$exclude_ids)) {
  df_sat  <- df_sat  %>% filter(!ID %in% CFG$exclude_ids)
  df_surp <- df_surp %>% filter(!ID %in% CFG$exclude_ids)
  df_mrt  <- df_mrt  %>% filter(!ID %in% CFG$exclude_ids)
  df_vviq <- df_vviq %>% filter(!ID %in% CFG$exclude_ids)
}

cat(sprintf("Scaling-task timeouts : %d (%.2f%%)\n",
            sum(df_sca$sca_timeout), 100*mean(df_sca$sca_timeout)))
cat(sprintf("CD timeouts (rt=3.000): %d (%.2f%% of load trials), all scored 0 in raw data\n",
            sum(df_sca$cd_timeout), 100*mean(df_sca$cd_timeout[df_sca$cd_setSize > 0])))
cat(sprintf("Unreachable targets   : %d (%.2f%%) - target > %.2f\n",
            sum(!df_sca$target_reachable), 100*mean(!df_sca$target_reachable), CFG$resp_scale_max))

QC_N <- list(sca_timeout = sum(df_sca$sca_timeout),
             cd_timeout  = sum(df_sca$cd_timeout),
             unreachable = sum(!df_sca$target_reachable),
             n_raw       = nrow(df_sca))

## -----------------------------------------------------------------------------
if (length(CFG$exclude_ids)) {
  cat(sprintf("Excluding participant(s) %s before analysis\n",
              paste(CFG$exclude_ids, collapse = ", ")))
  df_sca <- df_sca %>% filter(!ID %in% CFG$exclude_ids)
  log_step(df_sca, sprintf("participant(s) %s excluded",
                           paste(CFG$exclude_ids, collapse = ", ")))
}

df_sca <- df_sca %>% filter(is.na(cd_RT) | cd_RT >= CFG$cd_rt_min)
log_step(df_sca, sprintf("CD RT >= %.2f s (anticipatory removed)", CFG$cd_rt_min))

df_sca <- df_sca %>% filter(!sca_timeout)
log_step(df_sca, "scaling-task timeouts removed")

df_sca <- df_sca %>%
  mutate(cd_accuracy = ifelse(cd_timeout, NA, cd_accuracy),
         cd_RT       = ifelse(cd_timeout, NA, cd_RT))
cat(sprintf("CD timeouts recoded to NA (rows kept): %d\n", sum(df_sca$cd_timeout)))

df_sca <- df_sca %>%
  group_by(ID) %>%
  mutate(.q1 = quantile(scale_response, .25, na.rm = TRUE),
         .q3 = quantile(scale_response, .75, na.rm = TRUE),
         .iqr = .q3 - .q1,
         is_outlier = scale_response < .q1 - CFG$iqr_mult * .iqr |
                      scale_response > .q3 + CFG$iqr_mult * .iqr) %>%
  ungroup()
cat(sprintf("IQR outliers (%.1f x IQR, per participant): %d (%.2f%%)\n",
            CFG$iqr_mult, sum(df_sca$is_outlier, na.rm = TRUE),
            100*mean(df_sca$is_outlier, na.rm = TRUE)))
df_sca <- df_sca %>% filter(!is_outlier) %>% select(-.q1, -.q3, -.iqr, -is_outlier)
log_step(df_sca, sprintf("scale_response %.1f x IQR outliers removed", CFG$iqr_mult))

kable(excl_log, caption = "Exclusion cascade (trial level)")

## -----------------------------------------------------------------------------
participant_stats <- df_sca %>%
  group_by(ID) %>%
  summarise(
    n_trials       = n(),
    mean_response  = mean(scale_response, na.rm = TRUE),
    sd_response    = sd(scale_response, na.rm = TRUE),
    mean_target    = mean(scale_targetScale, na.rm = TRUE),
    mean_deviation_rate = mean(scale_deviationRate, na.rm = TRUE),
    median_response = median(scale_response, na.rm = TRUE),
    correlation    = cor(scale_response, scale_targetScale, use = "complete.obs"),
    tracking_slope = coef(lm(scale_response ~ scale_targetScale))[2],
    prop_near_one  = mean(scale_response >= CFG$near_one_lo &
                          scale_response <= CFG$near_one_hi, na.rm = TRUE),
    mean_abs_deviation = mean(abs(scale_deviationRate), na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(mean_response)

kable(participant_stats, digits = 3, caption = "Participant-level statistics")

ggplot(participant_stats, aes(x = reorder(ID, -prop_near_one), y = prop_near_one)) +
  geom_bar(stat = "identity", fill = "steelblue", alpha = .7) +
  geom_hline(yintercept = CFG$near_one_thresh, colour = "red", linetype = "dashed") +
  coord_flip() +
  labs(title = "Proportion of responses at the slider floor (fit-to-frame)",
       subtitle = sprintf("window [%.2f, %.2f]; dashed line = exclusion threshold",
                          CFG$near_one_lo, CFG$near_one_hi),
       x = "Participant", y = "Proportion") +
  theme_minimal()

ggplot(participant_stats, aes(x = prop_near_one, y = tracking_slope)) +
  geom_point(size = 2, alpha = .8) +
  geom_hline(yintercept = 0, linetype = "dotted") +
  geom_vline(xintercept = CFG$near_one_thresh, colour = "red", linetype = "dashed") +
  labs(title = "Exclusion criterion vs. an orthogonal engagement measure",
       subtitle = "tracking_slope = within-participant slope of response on target (1 = veridical)",
       x = "Proportion of responses at the floor", y = "Tracking slope") +
  theme_minimal()

## -----------------------------------------------------------------------------
flagged_ids <- participant_stats %>%
  filter(prop_near_one > CFG$near_one_thresh) %>% pull(ID)

cat("Non-compliant (n =", length(flagged_ids), "):", paste(flagged_ids, collapse = ", "), "\n")
cat("Compliant     (n =", nrow(participant_stats) - length(flagged_ids), ")\n\n")

cat("Tracking slope, compliant   : M =",
    round(mean(participant_stats$tracking_slope[!participant_stats$ID %in% flagged_ids]), 3), "\n")
cat("Tracking slope, non-compliant: M =",
    round(mean(participant_stats$tracking_slope[participant_stats$ID %in% flagged_ids]), 3), "\n")

df_sca <- df_sca %>%
  mutate(participant_compliance = ifelse(ID %in% flagged_ids, "non_compliant", "compliant"))

df_sca_final <- df_sca %>% select(-image)

## -----------------------------------------------------------------------------
df_sca_final$cd_setSize <- as.factor(df_sca_final$cd_setSize)
df_sca_final$cd_change  <- as.factor(df_sca_final$cd_change)
df_sca_final$block      <- as.factor(df_sca_final$block)

df_sca_final <- df_sca_final %>%
  mutate(cd_maintained = case_when(
    as.character(cd_setSize) == "0" ~ NA,
    cd_timeout                      ~ NA,
    TRUE                            ~ cd_accuracy == 1
  ))

keep_correct <- function(d) {
  dplyr::filter(d, as.character(cd_setSize) == "0" |
                   (!cd_timeout & as.character(cd_accuracy) == "1"))
}

df_sca_final_cor <- keep_correct(df_sca_final)
cat("Correct-trial subset:", nrow(df_sca_final_cor), "of", nrow(df_sca_final), "trials\n")

## -----------------------------------------------------------------------------
imageId_sat <- df_sat %>%
  group_by(ID, imageID) %>%
  summarize(mean_deviation_sat = mean(sat_deviationRate/targetSat, na.rm = TRUE)) %>%
  filter(is.nan(imageID) != TRUE) 

df_sca_final <- df_sca_final %>%
  left_join(imageId_sat, by = c("ID", "imageID"))

df_surp <- df_surp %>%
  rename(
    RT_surp = RT,
    response_surp = response
  )

df_sca_final <- df_sca_final %>%
  left_join(df_surp, by = c("ID", "imageID"))

df_vviq_mean <- df_vviq %>%
  rename(
    RT_vviq = RT,
    rating_vviq = rating
  ) %>%
  group_by(ID) %>%
  summarize(mean_vviq = mean(rating_vviq, na.rm = TRUE)) %>%
  ungroup() %>%
  mutate(
    vviq_label = case_when(
      mean_vviq < mean(mean_vviq) - sd(mean_vviq) ~ "lowVI",
      mean_vviq > mean(mean_vviq) + sd(mean_vviq) ~ "highVI",
      TRUE ~ "averageVI")
  )
    

df_sca_final<- df_sca_final%>%
  left_join(df_vviq_mean, by = c("ID")) 

df_sca_final$vviq_label <- as.factor(df_sca_final$vviq_label)

df_surp %>% group_by(ID) %>% summarize(mean(response_surp, na.rm = TRUE))

df <- df_sca_final

df <- df %>%
rename(
    sca_resp   = scale_response,
    sca_tar     = scale_targetScale,
    sca_devR   = scale_deviationRate,
    sca_devD       = deviation_diff,
    p_compliance = participant_compliance,
  ) %>%
  mutate(response_surp = response_surp - 3)

## -----------------------------------------------------------------------------

ggplot(df, aes(x = sca_tar, y = sca_resp, color = p_compliance)) +
  geom_point(alpha = 0.3) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "black") + 
  geom_smooth(method = "lm", color = "blue") + 
  facet_wrap(~ID) +
  theme_minimal() +
  labs(title = "Veridicality Check: Response vs Target",
       subtitle = "Dashed = Ideal Performance | Blue = Actual Trend") +
  coord_cartesian(ylim = c(0.9, 1.50))

## -----------------------------------------------------------------------------
cd_accuracy <- df %>%
  group_by(cd_setSize) %>%
  summarize(mean = mean(as.numeric(as.character(cd_accuracy)), na.rm = TRUE)) %>%
  filter(cd_setSize != 0)

deviation_byLoad <- df %>%
  group_by(cd_setSize) %>%
  summarize(meanDeviation = mean(sca_devR, na.rm = TRUE))

df$cd_accuracy <- as.factor(df$cd_accuracy)

reach <- function(d) if (PRIMARY_REACHABLE_ONLY) dplyr::filter(d, target_reachable) else d

df_cor          <- keep_correct(df)
df_comp         <- df %>% filter(p_compliance == "compliant")
df_non_comp     <- df %>% filter(p_compliance != "compliant")
df_comp_cor       <- reach(keep_correct(df_comp))     # <- PRIMARY dataset
df_non_comp_cor   <- reach(keep_correct(df_non_comp))
df_comp_cor_all   <- keep_correct(df_comp)                              # censored included
df_comp_cor_reach <- keep_correct(df_comp) %>% filter(target_reachable)  # censored excluded

nsub <- function(d) length(unique(d$ID))
frame_sizes <- data.frame(
  frame = c("df (all retained)", "df_cor", "df_comp", "df_non_comp",
            "df_comp_cor  (PRIMARY)", "df_non_comp_cor",
            "df_comp_cor_all  (censored targets included)",
            "df_comp_cor_reach  (censored targets excluded)"),
  n_trials = c(nrow(df), nrow(df_cor), nrow(df_comp), nrow(df_non_comp),
               nrow(df_comp_cor), nrow(df_non_comp_cor), nrow(df_comp_cor_all),
               nrow(df_comp_cor_reach)),
  n_subjects = c(nsub(df), nsub(df_cor), nsub(df_comp), nsub(df_non_comp),
                 nsub(df_comp_cor), nsub(df_non_comp_cor), nsub(df_comp_cor_all),
                 nsub(df_comp_cor_reach))
)
kable(frame_sizes, caption = "Analysis frames")

for (nm in c("df_cor", "df_comp_cor", "df_non_comp_cor", "df_comp_cor_all",
             "df_comp_cor_reach")) {
  d <- get(nm); d$cd_setSize <- relevel(as.factor(d$cd_setSize), ref = "0"); assign(nm, d)
}

## -----------------------------------------------------------------------------
yj_result <- powerTransform(df_comp_cor$sca_devR, family = "yjPower")
lambda_final <- yj_result$lambda

cat("Final lambda for all analyses:", lambda_final, "\n")

df <- df %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_cor <- df_cor %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_comp <- df_comp %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_non_comp <- df_non_comp %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_comp_cor <- df_comp_cor %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_non_comp_cor <- df_non_comp_cor %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_comp_cor_all <- df_comp_cor_all %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

df_comp_cor_reach <- df_comp_cor_reach %>%
  mutate(sca_devR_norm = yjPower(sca_devR, lambda = lambda_final))

## -----------------------------------------------------------------------------
write.csv(df, file.path(OUT_DIR, "df_BE_clean.csv"), row.names = FALSE)

df_short <- df %>% filter(cd_accuracy == 1 | cd_setSize == "0") %>% select(ID, cd_setSize, sca_devR, sca_devR_norm, p_compliance, mean_deviation_sat, response_surp, mean_vviq)
df_short <- df %>% select(ID, cd_setSize, sca_devR, sca_devR_norm, p_compliance, mean_deviation_sat, response_surp, mean_vviq)

df_means <- df_short %>%
  group_by(ID, cd_setSize, mean_vviq, p_compliance) %>%
  
  summarise(
    mean_sca_devR_norm  = mean(sca_devR_norm, na.rm = TRUE),
    mean_deviation_sat  = mean(mean_deviation_sat, na.rm = TRUE),
    mean_response_surp  = mean(response_surp, na.rm = TRUE),
    .groups = "drop" # Ungroup after summarizing to prevent future errors
  )

head(df_means)

df_wide <- df_means %>%
  pivot_wider(
    id_cols = c(ID, mean_vviq, p_compliance),
    
    names_from = cd_setSize,
    
    values_from = c(mean_sca_devR_norm, mean_deviation_sat, mean_response_surp),
    
    names_glue = "{.value}_Size{cd_setSize}"
  )

glimpse(df_wide)

write.csv(df_wide, file.path(OUT_DIR, "df_BE_short_all_clean.csv"))

## -----------------------------------------------------------------------------

test_model_assumptions <- function(dv_name, data) {
  
  cat("\n========================================\n")
  cat("Testing:", dv_name, "\n")
  cat("========================================\n")
  my_control <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 100000))

  formula_str <- paste0(dv_name, " ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID)")
  model <- lmer(as.formula(formula_str), data = data, control = my_control, REML = TRUE)

  resids <- resid(model)
  
  if(length(resids) <= 5000) {
    sw_test <- shapiro.test(resids)
    cat("Shapiro-Wilk on residuals: W =", round(sw_test$statistic, 4), 
        ", p =", format.pval(sw_test$p.value, digits = 3), "\n")
  }
  
  par(mfrow = c(2, 2))
  
  qqnorm(resids, main = paste("Q-Q Plot:", dv_name))
  qqline(resids, col = "red", lwd = 2)
  
  plot(fitted(model), resids,
       main = paste("Residuals vs Fitted:", dv_name),
       xlab = "Fitted", ylab = "Residuals")
  abline(h = 0, col = "red", lwd = 2)
  
  plot(fitted(model), sqrt(abs(resids)),
       main = paste("Scale-Location:", dv_name),
       xlab = "Fitted", ylab = "√|Residuals|")
  
  hist(resids, breaks = 30, main = paste("Residuals:", dv_name),
       xlab = "Residuals", col = "lightblue")
  
  par(mfrow = c(1, 1))
  
  return(model)
}

models <- list(
  yj = test_model_assumptions("sca_devR_norm", df_comp_cor),
  raw = test_model_assumptions("sca_devR", df_comp_cor)

)

cat("\n=== MODEL COMPARISON ===\n")
AIC_comparison <- data.frame(
  Transformation = c("raw","yj"),
  AIC = c(AIC(models$raw), AIC(models$yj)
          )
) %>%
  arrange(AIC)

print(AIC_comparison)
cat("\nBest model (lowest AIC):", AIC_comparison$Transformation[1], "\n")

## -----------------------------------------------------------------------------
my_control <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 100000))

model_maximal_cor <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df_comp_cor, control = my_control)

summary(model_maximal_cor)

tab_model(model_maximal_cor, 
          title = "Maximal Model: Deviation Rate",
          dv.labels = "Normalized Deviation Rate",
          show.stat = TRUE)

## -----------------------------------------------------------------------------
df_comp_cor <- df_comp_cor %>% 
  mutate(sca_diff = sca_resp - sca_tar) # Create the difference score first

df_comp_cor$sca_tar_centered <- scale(df_comp_cor$sca_tar, center = TRUE, scale = FALSE)

model_centered <- lmer(sca_diff ~ cd_setSize * sca_tar_centered + (1 | ID) + (1 | imageID), 
                       data = df_comp_cor, 
                       control = my_control)

tab_model(model_centered, 
          title = "Difference Score Model (Compliant Participants)",
          dv.labels = "Response - Target Deviation",
          show.stat = TRUE)

qqnorm(resid(model_centered))
qqline(resid(model_centered), col = "red")

hist(resid(model_centered), breaks = 50, main = "Distribution of Residuals")

plot(model_centered)

## -----------------------------------------------------------------------------
df_non_comp_cor <- df_non_comp_cor %>% 
  mutate(sca_diff = sca_resp - sca_tar) # Create the difference score first

df_non_comp_cor$sca_tar_centered <- scale(df_non_comp_cor$sca_tar, center = TRUE, scale = FALSE)

model_centered_nonComp <- lmer(sca_diff ~ cd_setSize * sca_tar_centered + (1 | ID) + (1 | imageID), 
                       data = df_non_comp_cor, 
                       control = my_control)

tab_model(model_centered_nonComp, 
          title = "Difference Score Model (Non-Compliant Participants)",
          dv.labels = "Response - Target Deviation",
          show.stat = TRUE)

## -----------------------------------------------------------------------------

model_centered_Comp_resp <- lmer(sca_resp ~ cd_setSize * sca_tar_centered + (1 | ID) + (1 | imageID), 
                       data = df_comp_cor, 
                       control = my_control)

tab_model(model_centered_Comp_resp, 
          title = "Comp-Resp Model (Compliant)",
          dv.labels = "Response",
          show.stat = TRUE)

model_centered_nonComp_resp <- lmer(sca_resp ~ cd_setSize * sca_tar_centered + (1 | ID) + (1 | imageID), 
                       data = df_non_comp_cor, 
                       control = my_control)

tab_model(model_centered_nonComp_resp, 
          title = "Comp-Resp Model (Non-Compliant)",
          dv.labels = "Response",
          show.stat = TRUE)

## -----------------------------------------------------------------------------

model_maximal <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df_comp, control = my_control)

model_maximal_all_cor <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df_cor, control = my_control)
model_maximal_all <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df, control = my_control)
model_maximal_nonComp_cor <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df_non_comp_cor, control = my_control)
model_maximal_nonComp <- lmer(sca_devR_norm ~ cd_setSize + (1 + cd_setSize | ID) + (1 + cd_setSize | imageID), data = df_non_comp, control = my_control)

tab_model(model_maximal, model_maximal_all_cor, model_maximal_all, model_maximal_nonComp_cor,
          dv.labels = c("Compliant", "Correct", "All", "Non-Compliant Correct"),
          title = "Exploratory: Model Comparison Across Groups (Deviation Rate)")

## -----------------------------------------------------------------------------
df_first_retrieval <- df_comp_cor %>% 
  filter(trial <= 12)

mdl_first_retrieval <- lmer(sca_diff ~ cd_setSize*sca_tar_centered + (1 | ID) + (1 | imageID), 
                       data = df_first_retrieval, 
                       control = my_control)

tab_model(mdl_first_retrieval, title = "First Retrieval Within Block")

## -----------------------------------------------------------------------------
df_comp_cor$retrieval_rep <- as.factor(df_comp_cor$retrieval_rep)

mdl_retrieval_rep_full <- lmer(sca_diff ~ cd_setSize*sca_tar_centered*retrieval_rep + (1 | ID) + (1 | imageID), 
                       data = df_comp_cor, 
                       control = my_control)

summary(mdl_retrieval_rep_full)

mdl_retrieval_rep <- lmer(sca_diff ~ sca_tar_centered*retrieval_rep + (1 | ID) + (1 | imageID), 
                       data = df_comp_cor, 
                       control = my_control)

summary(mdl_retrieval_rep)

## ----serial-dependence--------------------------------------------------------
d_serial <- df_comp_cor %>%
  group_by(ID, block, imageID) %>% filter(n() == 3) %>% ungroup() %>%
  arrange(ID, block, imageID, retrieval_rep) %>%
  group_by(ID, block, imageID) %>%
  mutate(prev_lr = dplyr::lag(log_ratio)) %>%
  ungroup() %>%
  mutate(logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar), na.rm = TRUE)))

cat("complete triads:", nrow(d_serial) / 3,
    "| participants:", length(unique(d_serial$ID)),
    "| lagged trials:", sum(!is.na(d_serial$prev_lr)), "\n")

cat("mean within-triad SD of the studied view (0 by design):",
    round(mean(tapply(d_serial$sca_tar,
                      paste(d_serial$ID, d_serial$block, d_serial$imageID),
                      sd), na.rm = TRUE), 6), "\n\n")

m_serial_raw  <- lmer(log_ratio ~ prev_lr + (1 + prev_lr | ID) + (1 | imageID),
                      data = d_serial, control = my_control)
m_serial_ctrl <- lmer(log_ratio ~ prev_lr + logT_c + (1 + logT_c | ID) + (1 | imageID),
                      data = d_serial, control = my_control)

cat("prev response, UNCONTROLLED   b =", round(fixef(m_serial_raw)["prev_lr"], 3),
    "  <- inflated by the shared target\n\n")
cat("prev response, studied view controlled:\n")
print(round(summary(m_serial_ctrl)$coefficients, 4))

## ----retrieval-repetition-dispersion------------------------------------------
d_rep <- df_comp_cor %>%
  mutate(logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar), na.rm = TRUE)))

m_rep <- lmer(log_ratio ~ retrieval_rep + logT_c + (1 + logT_c | ID) + (1 | imageID),
              data = d_rep, control = my_control)
print(anova(m_rep))
print(round(summary(m_rep)$coefficients, 4))

cat("\nmean and dispersion of boundary error at each retrieval:\n")
d_rep %>%
  group_by(retrieval_rep) %>%
  summarise(n              = n(),
            mean_log_ratio = round(mean(log_ratio, na.rm = TRUE), 4),
            sd_log_ratio   = round(sd(log_ratio,   na.rm = TRUE), 3),
            .groups = "drop") %>%
  as.data.frame() %>% print()

## ----triad-subset-representativeness------------------------------------------
cat("mean log_ratio, full primary frame :", round(mean(df_comp_cor$log_ratio, na.rm = TRUE), 4), "\n")
cat("mean log_ratio, complete triads    :", round(mean(d_serial$log_ratio,    na.rm = TRUE), 4), "\n")
cat("trials:", nrow(df_comp_cor), "->", nrow(d_serial), "\n\n")

cat("boundary error by change-detection accuracy (compliant participants):\n")
df_comp %>%
  group_by(cd_accuracy) %>%
  summarise(n = n(), mean_log_ratio = round(mean(log_ratio, na.rm = TRUE), 4),
            .groups = "drop") %>%
  as.data.frame() %>% print()

## -----------------------------------------------------------------------------

## -----------------------------------------------------------------------------

df_surp_uniq <- df_comp %>%
  filter(!is.na(response_surp)) %>%
  distinct(ID, imageID, .keep_all = TRUE)
cat(sprintf("surprise ratings: %d trial rows -> %d unique (participant, image) observations\n",
            sum(!is.na(df_comp$response_surp)), nrow(df_surp_uniq)))

model_surp <- lmer(response_surp ~ 1 + (1 | ID) + (1 | imageID),
                   data = df_surp_uniq, control = my_control)
tab_model(model_surp, title = "Surprise Task: Baseline (Compliant Participants)")

## -----------------------------------------------------------------------------
model_surp_cd__compVSnoncomp <- lmer(response_surp ~ cd_setSize*p_compliance + (1 + cd_setSize| ID) + (1 + cd_setSize| imageID), data = df, control = my_control)
tab_model(model_surp_cd__compVSnoncomp, title = "Surprise Task: Compliance vs. Load Interaction")

model_surp_compVSnoncomp <- lmer(response_surp ~ p_compliance + (1 | ID) + (1 | imageID), data = df, control = my_control)
tab_model(model_surp_compVSnoncomp, title = "Surprise Task: Compliance Groups Comparison")

## -----------------------------------------------------------------------------

df_load <- df %>% filter(cd_setSize != "0")
df_load$cd_accuracy <- as.factor(df_load$cd_accuracy)

df_load <- df_load %>%
  mutate(cd_response = case_when(
    cd_change == 1 & cd_accuracy == 1 ~ 1,
    cd_change == 1 & cd_accuracy == 0 ~ 0,
    
    cd_change == 0 & cd_accuracy == 1 ~ 0,
    cd_change == 0 & cd_accuracy == 0 ~ 1,
    
    TRUE ~ NA_real_
  ))
df_individual_dprime <- df_load %>%
  filter(!is.na(cd_response)) %>%
  group_by(ID, cd_setSize) %>%
  
  summarise(
    hits = sum(cd_change == 1 & cd_response == 1),
    misses = sum(cd_change == 1 & cd_response == 0),
    fas = sum(cd_change == 0 & cd_response == 1),
    crs = sum(cd_change == 0 & cd_response == 0),
    .groups = "drop"
  ) %>%
  
  mutate(
    hit_rate_adj = (hits + 0.5) / (hits + misses + 1),
    fa_rate_adj = (fas + 0.5) / (fas + crs + 1),
    
    d_prime = qnorm(hit_rate_adj) - qnorm(fa_rate_adj)
  )

df_group_summary <- df_individual_dprime %>%
  group_by(cd_setSize) %>%
  summarise(
    mean_dprime = mean(d_prime),
    se_dprime = sd(d_prime) / sqrt(n()), # Standard Error for error bars
    .groups = "drop"
  )

print(df_group_summary)

ggplot(df_group_summary, aes(x = factor(cd_setSize), y = mean_dprime, fill = factor(cd_setSize))) +
  geom_col(width = 0.6, alpha = 0.8, show.legend = FALSE) +
  
  geom_errorbar(aes(ymin = mean_dprime - se_dprime, 
                    ymax = mean_dprime + se_dprime), 
                width = 0.1) +
  
  labs(
    title = "Average Sensitivity (d') by Set Size",
    subtitle = "Error bars represent Standard Error of the Mean",
    x = "Set Size",
    y = "Average d'"
  ) +
  theme_minimal()

## -----------------------------------------------------------------------------
df_check <- df_load %>%
  filter(!is.na(cd_response)) %>%
  group_by(ID, cd_setSize) %>%
  summarise(
    mean_acc = mean(as.numeric(as.character(cd_accuracy)), na.rm = TRUE),
    
    hits = sum(cd_change == 1 & cd_response == 1),
    misses = sum(cd_change == 1 & cd_response == 0),
    fas = sum(cd_change == 0 & cd_response == 1),
    crs = sum(cd_change == 0 & cd_response == 0),
    .groups = "drop"
  ) %>%
  mutate(
    hit_rate_adj = (hits + 0.5) / (hits + misses + 1),
    fa_rate_adj = (fas + 0.5) / (fas + crs + 1),
    d_prime = qnorm(hit_rate_adj) - qnorm(fa_rate_adj)
  )

cor_val <- cor(df_check$mean_acc, df_check$d_prime, use = "complete.obs")
cat(sprintf("mean accuracy range: %.3f to %.3f (should be within 0-1)\n",
            min(df_check$mean_acc), max(df_check$mean_acc)))
print(paste("Correlation r =", round(cor_val, 3)))

ggplot(df_check, aes(x = mean_acc, y = d_prime, color = factor(cd_setSize))) +
  geom_point(size = 3, alpha = 0.7) +
  geom_smooth(method = "lm", se = FALSE, color = "black", linetype = "dashed") +
  labs(
    title = paste("Correlation between Accuracy and d' (r =", round(cor_val, 2), ")"),
    subtitle = "If r > 0.9, Accuracy is a safe proxy for Sensitivity",
    x = "Mean Accuracy",
    y = "Sensitivity (d')",
    color = "Set Size"
  ) +
  theme_minimal()

## -----------------------------------------------------------------------------

cd_comp_vs_non <- glmer(
  cd_accuracy ~ p_compliance * cd_setSize + (1 + cd_setSize | ID), 
  data = df_load, 
  family = "binomial",
  control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
)

tab_model(cd_comp_vs_non, title = "Change Detection: Accuracy Analysis")

library(emmeans)

emm_load <- emmeans(cd_comp_vs_non, ~ cd_setSize | p_compliance, type = "response")

print(emm_load)

pairs(emm_load, adjust = "bonferroni")

emm_compliance <- emmeans(cd_comp_vs_non, ~ p_compliance | cd_setSize, type = "response")

print(emm_compliance)

pairs(emm_compliance, adjust = "Tukey")

## -----------------------------------------------------------------------------
agg <- function(d) d %>%
  group_by(ID) %>%
  summarize(
    mean_vviq = mean(mean_vviq, na.rm = TRUE),
    mean_response_surp = mean(response_surp, na.rm = TRUE),
    mean_devR = mean(log(sca_resp) - log(sca_tar), na.rm = TRUE),
    .groups = "drop"
  ) %>%
  filter(!is.na(mean_vviq) & !is.na(mean_response_surp) & !is.na(mean_devR))

df_corr_analysis      <- agg(df)        # full sample, as in the original script
df_corr_analysis_comp <- agg(df_comp)   # compliant only, PRIMARY

cat(sprintf("individual-difference correlations: full sample n = %d, compliant n = %d\n",
            nrow(df_corr_analysis), nrow(df_corr_analysis_comp)))

cor_test_result <- cor.test(df_corr_analysis$mean_vviq, 
                            df_corr_analysis$mean_response_surp)
cor_test_result2 <- cor.test(df_corr_analysis$mean_vviq, 
                            df_corr_analysis$mean_devR)
print(cor_test_result)
print(cor_test_result2)

p_value <- cor_test_result$p.value
r_value <- cor_test_result$estimate

p_value2 <- cor_test_result2$p.value
r_value2 <- cor_test_result2$estimate

alpha <- 0.05

if(p_value < alpha) {
  sig_status <- "Significant"
  cat("\nRESULT: The correlation is SIGNIFICANT for surprise task (p <", alpha, ")\n")
} else {
  sig_status <- "Not Significant"
  cat("\nRESULT: The correlation is NOT SIGNIFICANT for surprise task (p >=", alpha, ")\n")
}

if(p_value2 < alpha) {
  sig_status <- "Significant"
  cat("\nRESULT: The correlation is SIGNIFICANT for sca_devR (p <", alpha, ")\n")
} else {
  sig_status <- "Not Significant"
  cat("\nRESULT: The correlation is NOT SIGNIFICANT for sca_devR (p >=", alpha, ")\n")
}

## -----------------------------------------------------------------------------

df_mrt <- rd('all_mrt_data.csv')

df_mrt_answers <- data.frame(
  image = 1:24, 
  key1 = c(1,1,2,2,1,1,2,2,2,1,3,2,1,2,2,1,2,2,1,1,2,2,1,1), 
  key2 = c(3,4,4,3,3,4,4,3,4,4,4,3,2,4,3,4,4,3,3,4,4,3,4,3)
)

df_mrt <- df_mrt %>% 
  left_join(df_mrt_answers, by = "image") %>%
  mutate(
    response1 = ifelse(is.nan(response1), NA, response1),
    response2 = ifelse(is.nan(response2), NA, response2),
    
    score = case_when(
      is.na(response1) & is.na(response2) ~ NA_real_,
      
      (!is.na(response1) & !is.na(response2) & response1 == response2) ~ 0,
      
      (!is.na(response1) & !is.na(response2) & 
       ((response1 == key1 & response2 == key2) | (response1 == key2 & response2 == key1))) ~ 2,
      
      (!is.na(response1) & (response1 == key1 | response1 == key2) & 
       (is.na(response2) | (response2 != key1 & response2 != key2))) ~ 1,
      
      (!is.na(response2) & (response2 == key1 | response2 == key2) & 
       (is.na(response1) | (response1 != key1 & response1 != key2))) ~ 1,
      
      TRUE ~ 0
    )
  )

df_mrt %>%
  select(image, response1, response2, key1, key2, score) %>%
  head(30)

## -----------------------------------------------------------------------------
df_mrt_summary <- df_mrt %>%
  group_by(ID) %>%
  summarize(n_items_answered = sum(!is.na(score)),
            total_mrt_score   = ifelse(n_items_answered == 0, NA_real_,
                                       sum(score == 2, na.rm = TRUE)),
            mrt_score_partial = ifelse(n_items_answered == 0, NA_real_,
                                       sum(score, na.rm = TRUE)),
            .groups = "drop")

mrt_ok <- df_mrt_summary %>% filter(!is.na(total_mrt_score))
cat(sprintf("MRT (Vandenberg-Kuse, max 24): n = %d with usable data, M = %.2f, SD = %.2f, range %d-%d\n",
            nrow(mrt_ok), mean(mrt_ok$total_mrt_score), sd(mrt_ok$total_mrt_score),
            min(mrt_ok$total_mrt_score), max(mrt_ok$total_mrt_score)))
print(t.test(mrt_ok$total_mrt_score, mu = 24/6))
cat(sprintf("agreement between the two scoring rules: r = %.3f\n",
            cor(df_mrt_summary$total_mrt_score, df_mrt_summary$mrt_score_partial,
                use = "complete.obs")))

cat(sprintf("participants with no usable MRT data (score set to NA): %d of %d\n",
            sum(df_mrt_summary$n_items_answered == 0), nrow(df_mrt_summary)))

df_corr_mrt <- df_corr_analysis %>%
  left_join(df_mrt_summary, by = "ID") %>%
  filter(!is.na(total_mrt_score))

cor_mrt_surp <- cor.test(df_corr_mrt$total_mrt_score, df_corr_mrt$mean_response_surp)
cor_mrt_devR <- cor.test(df_corr_mrt$total_mrt_score, df_corr_mrt$mean_devR)

cor_mrt_surp_alt <- cor.test(df_corr_mrt$mrt_score_partial, df_corr_mrt$mean_response_surp)
cor_mrt_devR_alt <- cor.test(df_corr_mrt$mrt_score_partial, df_corr_mrt$mean_devR)

kable(data.frame(
  correlation = c("MRT x boundary extension", "MRT x surprise rating"),
  `Vandenberg-Kuse` = c(sprintf("r = %+.3f, p = %.3f", cor_mrt_devR$estimate, cor_mrt_devR$p.value),
                        sprintf("r = %+.3f, p = %.3f", cor_mrt_surp$estimate, cor_mrt_surp$p.value)),
  `partial credit`  = c(sprintf("r = %+.3f, p = %.3f", cor_mrt_devR_alt$estimate, cor_mrt_devR_alt$p.value),
                        sprintf("r = %+.3f, p = %.3f", cor_mrt_surp_alt$estimate, cor_mrt_surp_alt$p.value)),
  n = nrow(df_corr_mrt), check.names = FALSE),
  caption = "MRT correlations under both scoring rules")

comp_corr <- df_corr_analysis_comp %>% left_join(df_mrt_summary, by = "ID")

id_tab <- function(x, y, lab, d) {
  d <- d %>% filter(!is.na(.data[[x]]), !is.na(.data[[y]]))
  ct <- cor.test(d[[x]], d[[y]])
  data.frame(correlation = lab, n = nrow(d), r = round(ct$estimate, 3),
             `95% CI` = sprintf("[%.2f, %.2f]", ct$conf.int[1], ct$conf.int[2]),
             p = round(ct$p.value, 3), check.names = FALSE)
}
kable(bind_rows(
  id_tab("mean_vviq","mean_devR","VVIQ x boundary extension", df_corr_analysis_comp),
  id_tab("mean_vviq","mean_response_surp","VVIQ x surprise rating", df_corr_analysis_comp),
  id_tab("total_mrt_score","mean_devR","MRT x boundary extension", comp_corr),
  id_tab("total_mrt_score","mean_response_surp","MRT x surprise rating", comp_corr)),
  caption = "Individual differences, PRIMARY (compliant) sample", row.names = FALSE)

kable(bind_rows(
  id_tab("mean_vviq","mean_devR","VVIQ x boundary extension", df_corr_analysis),
  id_tab("mean_vviq","mean_response_surp","VVIQ x surprise rating", df_corr_analysis),
  id_tab("total_mrt_score","mean_devR","MRT x boundary extension", df_corr_mrt),
  id_tab("total_mrt_score","mean_response_surp","MRT x surprise rating", df_corr_mrt)),
  caption = "Individual differences, full sample (robustness)", row.names = FALSE)


print(cor_mrt_surp)
print(cor_mrt_devR)

alpha <- 0.05
for (res in list(list(cor_mrt_surp, "MRT vs Surprise Response"), 
                 list(cor_mrt_devR, "MRT vs sca_devR"))) {
  cat(sprintf("\n%s: r = %.3f, p = %.4f --> %s\n",
              res[[2]], res[[1]]$estimate, res[[1]]$p.value,
              ifelse(res[[1]]$p.value < alpha, "SIGNIFICANT", "NOT SIGNIFICANT")))
}

## -----------------------------------------------------------------------------
df_comp_cor$tar_c <- as.numeric(df_comp_cor$sca_tar - mean(df_comp_cor$sca_tar, na.rm = TRUE))

mdl_track <- lmer(sca_resp ~ cd_setSize * tar_c + (1 + tar_c | ID) + (1 | imageID),
                  data = df_comp_cor, control = my_control)

mdl_diff  <- lmer(sca_diff ~ cd_setSize * tar_c + (1 + tar_c | ID) + (1 | imageID),
                  data = df_comp_cor, control = my_control)

b_track <- fixef(mdl_track)[["tar_c"]]
b_diff  <- fixef(mdl_diff)[["tar_c"]]
cat(sprintf("tracking slope (response ~ target) : %+.3f\n", b_track))
cat(sprintf("difference-score slope             : %+.3f\n", b_diff))
cat(sprintf("identity check  b_track - 1        : %+.3f   (equals the line above)\n", b_track - 1))

se_track <- sqrt(diag(vcov(mdl_track)))[["tar_c"]]
t_vs1 <- (b_track - 1) / se_track
cat(sprintf("\nH0: slope = 1  ->  t = %.2f, SE = %.3f, |b-1| = %.3f\n", t_vs1, se_track, abs(b_track - 1)))
cat(sprintf("H0: slope = 0  ->  t = %.2f\n", b_track / se_track))

tab_model(mdl_track, mdl_diff, show.stat = TRUE,
          dv.labels = c("Response (interpretable)", "Response - Target (difference score)"),
          title = "Same data, two parameterisations")

## -----------------------------------------------------------------------------
slopes <- df_comp_cor %>%
  group_by(ID) %>%
  summarise(slope = coef(lm(sca_resp ~ sca_tar))[2],
            r     = cor(sca_resp, sca_tar), .groups = "drop")

cat(sprintf("participant tracking slopes: M = %.3f, SD = %.3f, range [%.2f, %.2f]\n",
            mean(slopes$slope), sd(slopes$slope), min(slopes$slope), max(slopes$slope)))
cat(sprintf("participants with slope > 0.5 (at least half-veridical): %d of %d\n",
            sum(slopes$slope > .5), nrow(slopes)))

ggplot(slopes, aes(x = slope)) +
  geom_histogram(bins = 20, fill = "grey70", colour = "grey40") +
  geom_vline(xintercept = 1, colour = "forestgreen", linewidth = 1) +
  geom_vline(xintercept = 0, colour = "red", linetype = "dashed") +
  annotate("text", x = 1, y = Inf, label = "veridical", vjust = 1.6, hjust = -.1,
           colour = "forestgreen") +
  labs(title = "Per-participant tracking slope (response on target)",
       subtitle = "Compliant participants, correct trials",
       x = "Slope", y = "Participants") +
  theme_minimal()

ggplot(df_comp_cor, aes(x = sca_tar, y = sca_resp)) +
  geom_point(alpha = .12) +
  geom_abline(slope = 1, intercept = 0, colour = "forestgreen", linewidth = 1) +
  geom_smooth(method = "lm", colour = "steelblue") +
  labs(title = "Response vs studied magnification",
       subtitle = "green = veridical reproduction, blue = observed",
       x = "Target scale (studied)", y = "Response scale") +
  theme_minimal()

## -----------------------------------------------------------------------------
STEP <- (CFG$resp_scale_max - CFG$resp_scale_min) / 127   # one wheel step
CEIL <- CFG$resp_scale_max

cens <- df_comp_cor_all %>%
  mutate(censored   = sca_tar > CEIL,                 # studied view unmatchable
         at_ceiling = sca_resp >= CEIL - 1e-9,        # response at the top step
         near_ceil  = sca_resp >= CEIL - 3 * STEP,    # within three steps of it
         slack      = CEIL - sca_resp)                # headroom left unused

cat(sprintf("Censored trials: %d of %d (%.1f%%), in %d of %d participants\n",
    sum(cens$censored), nrow(cens), 100*mean(cens$censored),
    sum(tapply(cens$censored, cens$ID, any)), n_distinct(cens$ID)))

kable(cens %>%
  group_by(`studied view` = ifelse(censored, "unmatchable (> 1.5)", "matchable")) %>%
  summarise(n = n(),
            `at 1.500` = sprintf("%d (%.2f%%)", sum(at_ceiling), 100*mean(at_ceiling)),
            `within 3 steps` = sprintf("%d (%.2f%%)", sum(near_ceil), 100*mean(near_ceil)),
            `mean response` = round(mean(sca_resp), 3),
            `unused steps` = round(mean(slack)/STEP), .groups = "drop"),
  caption = "Ceiling pile-up: present only if the wheel's limit stopped people")

print(fisher.test(table(cens$censored, cens$at_ceiling)))

## -----------------------------------------------------------------------------
tr <- cens %>% filter(!censored) %>% mutate(logT = log(sca_tar))
te <- cens %>% filter(censored)  %>% mutate(logT = log(sca_tar))

m_extrap <- lmer(log(sca_resp) ~ logT + (1 + logT | ID) + (1 | imageID),
                 data = tr, control = my_control)
te$pred <- exp(predict(m_extrap, newdata = te, allow.new.levels = TRUE))

cat(sprintf("predicted mean response on unmatchable trials : %.4f\n", mean(te$pred)))
cat(sprintf("observed  mean response on unmatchable trials : %.4f\n", mean(te$sca_resp)))
cat(sprintf("observed - predicted : %+.4f (%.1f wheel steps)\n",
    mean(te$sca_resp) - mean(te$pred), (mean(te$sca_resp) - mean(te$pred))/STEP))
print(t.test(te$sca_resp, te$pred, paired = TRUE))

## -----------------------------------------------------------------------------
REF <- mean(log(df_comp_cor_all$sca_tar))
mkc <- function(d) d %>% mutate(log_ratio = log(sca_resp) - log(sca_tar),
                                logT_c    = as.numeric(log(sca_tar) - REF))

f_cens <- log_ratio ~ cd_setSize * logT_c + (1 + logT_c | ID) + (1 + logT_c | imageID)
m_all   <- lmer(f_cens, data = mkc(df_comp_cor_all),   control = my_control)
m_reach <- lmer(f_cens, data = mkc(df_comp_cor_reach), control = my_control)

kable(bind_rows(lapply(list(list("all trials", m_all), list("matchable only", m_reach)),
  function(x) {
    s <- summary(x[[2]])$coefficients
    ci <- s[1,1] + c(-1.96, 1.96) * s[1,2]
    data.frame(dataset = x[[1]], n = nobs(x[[2]]),
               BE = round(s[1,1], 4),
               `pct wider` = sprintf("%.1f%% [%.1f%%, %.1f%%]",
                   100*(exp(-s[1,1])-1), 100*(exp(-ci[2])-1), 100*(exp(-ci[1])-1)),
               `SE load2` = round(s["cd_setSize2",2], 5),
               `SE load4` = round(s["cd_setSize4",2], 5), check.names = FALSE)
  })), caption = sprintf("Both models evaluated at the same reference target (%.3f)", exp(REF)))

cat(sprintf("\nTrials showing boundary extension (signed error < 0):\n"))
cat(sprintf("  matchable trials only : %.1f%%  <- quote this one\n",
    100*mean((cens$sca_resp - cens$sca_tar)[!cens$censored] < 0)))
cat(sprintf("  unmatchable trials    : %.1f%% (guaranteed by construction)\n",
    100*mean((cens$sca_resp - cens$sca_tar)[cens$censored] < 0)))
cat(sprintf("  all trials            : %.1f%%\n",
    100*mean((cens$sca_resp - cens$sca_tar) < 0)))

## -----------------------------------------------------------------------------
m_comp <- lmer(sca_devR_norm ~ cd_setSize + (1 | ID) + (1 | imageID),
               data = df_comp_cor, control = my_control)
m_full <- lmer(sca_devR_norm ~ cd_setSize + (1 | ID) + (1 | imageID),
               data = reach(keep_correct(df)), control = my_control)

comp_tab <- rbind(
  data.frame(sample = "compliant only (primary)", n_subj = nsub(df_comp_cor),
             t(round(fixef(m_comp), 4))),
  data.frame(sample = "full sample", n_subj = nsub(df),
             t(round(fixef(m_full), 4)))
)
kable(comp_tab, caption = "Load effect with and without the compliance exclusion")

kable(participant_stats %>%
        mutate(group = ifelse(ID %in% flagged_ids, "non_compliant", "compliant")) %>%
        group_by(group) %>%
        summarise(n = n(),
                  mean_tracking_slope = round(mean(tracking_slope), 3),
                  mean_prop_at_floor  = round(mean(prop_near_one), 3),
                  mean_deviation      = round(mean(mean_deviation_rate), 3), .groups = "drop"),
      caption = "Exclusion groups on the criterion and on an orthogonal measure")

## -----------------------------------------------------------------------------
mdl_gauss_raw <- lmer(sca_diff      ~ cd_setSize + (1 | ID) + (1 | imageID),
                      data = df_comp_cor, control = my_control)
mdl_gauss_yj  <- lmer(sca_devR_norm ~ cd_setSize + (1 | ID) + (1 | imageID),
                      data = df_comp_cor, control = my_control)

par(mfrow = c(2, 2))
for (m in list(mdl_gauss_raw, mdl_gauss_yj)) {
  r <- resid(m); qqnorm(r, main = deparse(formula(m))[1]); qqline(r)
  hist(r, breaks = 40, main = "residuals", xlab = "")
}
par(mfrow = c(1, 1))

cat("Residual skew / kurtosis\n")
cat(sprintf("  raw signed error : skew %+.2f  kurtosis %.2f\n",
            moments::skewness(resid(mdl_gauss_raw)), moments::kurtosis(resid(mdl_gauss_raw))))
cat(sprintf("  Yeo-Johnson      : skew %+.2f  kurtosis %.2f\n",
            moments::skewness(resid(mdl_gauss_yj)),  moments::kurtosis(resid(mdl_gauss_yj))))

## ----fit-student-beta, include=FALSE------------------------------------------
if (RUN_BAYES) {
  bf_load <- bf(sca_diff ~ cd_setSize + (1 | ID) + (1 | imageID))

  fit_t <- brm(bf_load, data = df_comp_cor, family = student(),
               chains = 4, iter = 3000, warmup = 1000, cores = 4, seed = 1,
               file = file.path(BRMS_DIR, "fit_student"),
                  file_refit = "on_change")

  db <- df_comp_cor %>%
    mutate(y01 = (sca_resp - CFG$resp_scale_min) / (CFG$resp_scale_max - CFG$resp_scale_min),
           y01 = (y01 * (n() - 1) + 0.5) / n(),
           tar_c = as.numeric(sca_tar - mean(sca_tar, na.rm = TRUE)))

  fit_beta <- brm(y01 ~ cd_setSize * tar_c + (1 | ID) + (1 | imageID),
                  data = db, family = Beta(),
                  chains = 4, iter = 3000, warmup = 1000, cores = 4, seed = 1,
                  file = file.path(BRMS_DIR, "fit_beta"),
                  file_refit = "on_change")

}

## -----------------------------------------------------------------------------
if (RUN_BAYES) {
  print(summary(fit_t))
  print(summary(fit_beta))
  cat("\nStudent-t degrees of freedom (low nu = heavy tails, Gaussian is nu -> Inf):\n")
  print(posterior_summary(fit_t, variable = "nu"))
} else {
  cat("RUN_BAYES is FALSE - skipped.\n")
}

## -----------------------------------------------------------------------------
subj_means <- df_comp_cor %>% group_by(ID) %>% summarise(m = mean(sca_diff, na.rm = TRUE), .groups="drop")
sd_between <- sd(subj_means$m)
SESOI <- 0.60 * sd_between
cat(sprintf("between-participant SD of mean signed error : %.4f\n", sd_between))
cat(sprintf("SESOI (d = 0.60)                            : %.4f scale units\n", SESOI))

## -----------------------------------------------------------------------------
if (requireNamespace("bayestestR", quietly = TRUE)) {
  eq <- bayestestR::equivalence_test(mdl_gauss_raw, range = c(-SESOI, SESOI))
  print(eq)
  cat("\n'Accepted' = the whole CI lies inside the equivalence bound;",
      "'Undecided' = the CI overlaps the bound.\n")
} else cat("bayestestR not installed.\n")

## ----fit-bayes-null, include=FALSE--------------------------------------------
if (RUN_BAYES) {
  prior_load <- c(prior(normal(0, 0.5), class = "Intercept"),
                  prior(normal(0, 0.1), class = "b"),
                  prior(exponential(2),  class = "sd"),
                  prior(exponential(2),  class = "sigma"))

  fit_H1 <- brm(sca_diff ~ cd_setSize + (1 | ID) + (1 | imageID),
                data = df_comp_cor, prior = prior_load,
                chains = 4, iter = 8000, warmup = 2000, cores = 4, seed = 1,
                save_pars = save_pars(all = TRUE),
                file = file.path(BRMS_DIR, "fit_H1"),
                  file_refit = "on_change")

  fit_H0 <- brm(sca_diff ~ 1 + (1 | ID) + (1 | imageID),
                data = df_comp_cor,
                prior = prior_load[prior_load$class != "b", ],
                chains = 4, iter = 8000, warmup = 2000, cores = 4, seed = 1,
                save_pars = save_pars(all = TRUE),
                file = file.path(BRMS_DIR, "fit_H0"),
                  file_refit = "on_change")

  bf_null <- try(bayes_factor(fit_H1, fit_H0), silent = TRUE)
}

## -----------------------------------------------------------------------------
if (RUN_BAYES) {
  print(summary(fit_H1))

  cat("\n--- ROPE / equivalence on the posterior ---\n")
  print(bayestestR::rope(fit_H1, range = c(-SESOI, SESOI), ci = 0.95))
  print(bayestestR::equivalence_test(fit_H1, range = c(-SESOI, SESOI)))

  cat("\n--- Bayes factor, load model vs intercept-only (bridge sampling) ---\n")
  if (!inherits(bf_null, "try-error")) {
    cat(sprintf("BF_10 = %.5f\n", bf_null$bf))
    cat(sprintf("BF_01 (evidence FOR the null) = %.2f\n", 1 / bf_null$bf))
  } else cat("bridge sampling failed; rely on the ROPE result above.\n")
} else {
  cat("RUN_BAYES is FALSE - skipped.\n")
}

## -----------------------------------------------------------------------------
mrt_by_subj <- tapply(is.na(df_mrt$response1) & is.na(df_mrt$response2), df_mrt$ID, all)

miss <- data.frame(
  source = c("CD probe: no response, raw (cd_RT == 3.000)",
             "CD probe: no response, after trial exclusions (recoded NA, rows kept)",
             "Scaling task: deadline expired (trials dropped)",
             "Scaling task: studied view unreachable at test (target > 1.5)",
             "Saturation: NaN accuracy/deviation in raw file",
             "Surprise task: subject 11, whole task missing (trials)",
             "MRT: trials with neither response recorded",
             "MRT: participants with no usable trial at all",
             "VVIQ: ratings missing"),
  unit = c("trials","trials","trials","trials","trials","trials","trials","participants","ratings"),
  n = c(QC_N$cd_timeout,
        sum(df_sca_final$cd_timeout),
        QC_N$sca_timeout,
        QC_N$unreachable,
        sum(is.na(df_sat$sat_deviationRate)),
        sum(is.na(df_surp$imageID[df_surp$ID == 11])),
        sum(is.na(df_mrt$response1) & is.na(df_mrt$response2)),
        sum(mrt_by_subj),
        sum(is.na(df_vviq$rating)))
)
kable(miss, caption = "Missingness by source")

cat("Trials contributing to each model (listwise deletion is silent otherwise):\n")
for (nm in c("mdl_gauss_raw", "mdl_track", "mdl_diff")) {
  m <- get(nm)
  cat(sprintf("  %-16s n = %5d trials, %2d participants\n", nm, nobs(m),
              length(unique(m@frame$ID))))
}

## -----------------------------------------------------------------------------
dv <- df_comp_cor %>%
  mutate(R = sca_resp, T = sca_tar,
         devD = R - T, devR = (R - T)/T,
         log_ratio = log(R) - log(T), extent = 1 - T/R,
         T_c = as.numeric(T - mean(T)),
         logT_c = as.numeric(log(T) - mean(log(T))),
         tbin = cut(T, breaks = quantile(T, 0:4/4), include.lowest = TRUE,
                    labels = c("Q1 low","Q2","Q3","Q4 high")))

dv_specs <- c(devD = "T_c", devR = "T_c", log_ratio = "logT_c", extent = "T_c")

dv_table <- lapply(names(dv_specs), function(v) {
  tt <- dv_specs[[v]]
  m1 <- lmer(as.formula(sprintf("%s ~ cd_setSize + %s + (1|ID) + (1|imageID)", v, tt)),
             data = dv, control = my_control)
  m2 <- lmer(as.formula(sprintf("%s ~ cd_setSize + %s + I(%s^2) + (1|ID) + (1|imageID)", v, tt, tt)),
             data = dv, control = my_control)
  a  <- anova(m1, m2)
  sdb <- unname(tapply(resid(m1), dv$tbin, sd))
  data.frame(
    DV = v,
    resid_SD_lowT  = round(sdb[1], 4),
    resid_SD_highT = round(sdb[4], 4),
    hetero_ratio   = round(sdb[1]/sdb[4], 2),
    curvature_p    = signif(a$`Pr(>Chisq)`[2], 3),
    skew           = round(moments::skewness(resid(m1)), 3),
    kurtosis       = round(moments::kurtosis(resid(m1)), 3)
  )
}) %>% bind_rows()

kable(dv_table, caption = "Residual behaviour of each candidate DV (target term included)")

## -----------------------------------------------------------------------------
cat("Design facts the random-effects structure has to respect\n\n")
cat(sprintf("  load varies within participant                : %s\n",
    all(tapply(dv$cd_setSize, dv$ID, function(x) length(unique(x))) == 3)))
cat(sprintf("  load varies within (participant x image)      : %s\n",
    any(tapply(dv$cd_setSize, paste(dv$ID, dv$imageID), function(x) length(unique(x))) > 1)))
cat(sprintf("  distinct target values per image, across subj : %.1f\n",
    mean(tapply(round(dv$sca_tar, 6), dv$imageID, function(x) length(unique(x))))))

vc <- as.data.frame(VarCorr(lmer(sca_tar ~ 1 + (1|imageID) + (1|ID), data = dv)))
vc$pct <- round(100 * vc$vcov / sum(vc$vcov), 1)
kable(vc[, c("grp","vcov","pct")], row.names = FALSE,
      caption = "Variance in target scale: how much of it is a property of the image?")

## -----------------------------------------------------------------------------
re_specs <- list(
  "intercepts only"                        = "(1|ID) + (1|imageID)",
  "+ load slope by ID"                     = "(1 + cd_setSize|ID) + (1|imageID)",
  "+ load slope by ID and image (maximal)" = "(1 + cd_setSize|ID) + (1 + cd_setSize|imageID)",
  "+ target slope by ID"                   = "(1 + logT_c|ID) + (1|imageID)",
  "+ target slope by ID and image"         = "(1 + logT_c|ID) + (1 + logT_c|imageID)",
  "+ load and target slopes by ID"         = "(1 + cd_setSize + logT_c|ID) + (1|imageID)"
)

re_fits <- lapply(re_specs, function(f)
  suppressWarnings(lmer(as.formula(paste("log_ratio ~ cd_setSize + logT_c +", f)),
                        data = dv, control = my_control, REML = FALSE)))

kable(bind_rows(lapply(names(re_fits), function(nm) {
  m <- re_fits[[nm]]
  data.frame(structure = nm, npar = attr(logLik(m), "df"),
             AIC = round(AIC(m), 1), BIC = round(BIC(m), 1),
             singular = isSingular(m),
             load4 = round(fixef(m)[["cd_setSize4"]], 4),
             SE = round(sqrt(diag(vcov(m)))[["cd_setSize4"]], 4))
})), caption = "Random-effects ladder")

cat("\nLikelihood-ratio tests\n")
lrt <- function(a, b, lab) {
  x <- anova(re_fits[[a]], re_fits[[b]])
  cat(sprintf("  %-42s chisq = %6.2f, df = %d, p = %s\n", lab,
              x$Chisq[2], x$Df[2], signif(x$`Pr(>Chisq)`[2], 3)))
}
lrt(1, 2, "load slope by ID")
lrt(2, 3, "+ load slope by image")
lrt(1, 4, "target slope by ID")
lrt(4, 5, "+ target slope by image")

cat("\nBy-participant SD of the target slope vs its fixed effect:\n")
print(VarCorr(re_fits[[4]]))

## -----------------------------------------------------------------------------
mdl_final <- lmer(log_ratio ~ cd_setSize * logT_c + (1 + logT_c|ID) + (1 + logT_c|imageID),
                  data = dv, control = my_control)

tab_model(mdl_final, show.stat = TRUE, title = "Primary model: log boundary ratio",
          dv.labels = "log(response) - log(target)")
print(summary(mdl_final)$coefficients)

mdl_conservative <- suppressWarnings(
  lmer(log_ratio ~ cd_setSize * logT_c + (1 + cd_setSize + logT_c|ID) + (1|imageID),
       data = dv, control = my_control))
cat("\nLoad terms under the most conservative (singular) structure:\n")
print(round(summary(mdl_conservative)$coefficients[c("cd_setSize2","cd_setSize4"), ], 4))

## -----------------------------------------------------------------------------
b  <- fixef(mdl_final)[["(Intercept)"]]
ci <- confint(mdl_final, parm = "(Intercept)", method = "Wald")
cat(sprintf("Boundary extension: log ratio = %.4f [%.4f, %.4f]\n", b, ci[1], ci[2]))
cat(sprintf("  -> the reproduced view is %.1f%% wider in linear extent than studied [%.1f%%, %.1f%%]\n",
            100*(exp(-b) - 1), 100*(exp(-ci[2]) - 1), 100*(exp(-ci[1]) - 1)))

btr <- 1 + fixef(mdl_final)[["logT_c"]]
cat(sprintf("\nReproduction exponent (R proportional to T^b): b = %.3f (veridical = 1)\n", btr))

sm <- dv %>% group_by(ID) %>% summarise(m = mean(log_ratio), .groups = "drop")
SESOI_log <- 0.60 * sd(sm$m)
cat(sprintf("\nSESOI (d = 0.60) = %.4f log units\n", SESOI_log))
if (requireNamespace("bayestestR", quietly = TRUE))
  print(bayestestR::equivalence_test(mdl_final, range = c(-SESOI_log, SESOI_log)))

## -----------------------------------------------------------------------------
idz <- df_comp_cor %>%
  mutate(logR = log(sca_resp),
         log_ratio = log(sca_resp) - log(sca_tar),
         logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar))))

id_specs <- c("(1|ID)+(1|imageID)",
              "(1+logT_c|ID)+(1|imageID)",
              "(1+logT_c|ID)+(1+logT_c|imageID)")

kable(bind_rows(lapply(id_specs, function(sp) {
  me <- lmer(as.formula(paste("log_ratio ~ logT_c +", sp)), data = idz, control = my_control)
  mr <- lmer(as.formula(paste("logR      ~ logT_c +", sp)), data = idz, control = my_control)
  data.frame(`random effects` = sp,
             `error ~ target`    = round(fixef(me)[["logT_c"]], 4),
             `response ~ target` = round(fixef(mr)[["logT_c"]], 4),
             difference          = round(fixef(mr)[["logT_c"]] - fixef(me)[["logT_c"]], 4),
             check.names = FALSE)
})), caption = "The two slopes differ by exactly 1 under every structure")

## -----------------------------------------------------------------------------
surp_test <- function(d, lab) {
  x <- d %>% filter(!is.na(response_surp)) %>%
    distinct(ID, imageID, .keep_all = TRUE) %>%
    mutate(logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar))))
  m <- lmer(response_surp ~ logT_c + (1 + logT_c | ID) + (1 | imageID),
            data = x, control = my_control)
  s <- summary(m)$coefficients
  data.frame(sample = lab, n = nrow(x), k = n_distinct(x$ID),
             intercept = round(s[1,1], 3), `p intercept` = signif(s[1,5], 3),
             `logT slope` = round(s[2,1], 3), SE = round(s[2,2], 3),
             t = round(s[2,4], 2), p = signif(s[2,5], 3), check.names = FALSE)
}

kable(bind_rows(
  surp_test(df_comp,     "compliant, all trials"),
  surp_test(df_comp_cor, "compliant + correct"),
  surp_test(df,          "everyone"),
  surp_test(df %>% filter(p_compliance != "compliant"), "non-compliant only")),
  caption = "Surprise task: studied magnification predicting the closer/farther rating")

per_surp <- df_comp %>% filter(!is.na(response_surp)) %>%
  distinct(ID, imageID, .keep_all = TRUE) %>%
  mutate(logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar)))) %>%
  group_by(ID) %>% filter(n() > 10) %>%
  summarise(slope = coef(lm(response_surp ~ logT_c))[2], .groups = "drop")
cat(sprintf("per-participant slopes: M = %.2f, SD = %.2f, %d of %d negative\n",
            mean(per_surp$slope), sd(per_surp$slope),
            sum(per_surp$slope < 0), nrow(per_surp)))

## -----------------------------------------------------------------------------
carry <- df_comp %>% filter(!is.na(response_surp)) %>% distinct(ID, imageID, .keep_all = TRUE)

mdl_carry  <- lmer(response_surp ~ cd_setSize + (1 | ID) + (1 | imageID),
                   data = carry, control = my_control)
print(summary(mdl_carry)$coefficients)

c1 <- lmer(response_surp ~ cd_setSize + (1 | ID) + (1 | imageID), data = carry,
           control = my_control, REML = FALSE)
c0 <- lmer(response_surp ~ 1 + (1 | ID) + (1 | imageID), data = carry,
           control = my_control, REML = FALSE)
print(anova(c0, c1))

print(emmeans::emmeans(mdl_carry, ~ cd_setSize))

sm_c <- carry %>% group_by(ID) %>% summarise(m = mean(response_surp), .groups = "drop")
SESOI_surp <- 0.60 * sd(sm_c$m)
cat(sprintf("\nSESOI (d = 0.60) on the surprise scale = %.4f Likert units\n", SESOI_surp))
if (requireNamespace("bayestestR", quietly = TRUE))
  print(bayestestR::equivalence_test(mdl_carry, range = c(-SESOI_surp, SESOI_surp)))

## -----------------------------------------------------------------------------
icc_cell <- function(d, lab) {
  d <- d %>% mutate(cell = paste(ID, imageID),
                    logT_c = as.numeric(log(sca_tar) - mean(log(sca_tar))))
  f <- function(m) {
    v <- as.data.frame(VarCorr(m))
    v$vcov[v$grp == "cell"] / (v$vcov[v$grp == "cell"] + v$vcov[v$grp == "Residual"])
  }
  m_raw <- lmer(sca_resp ~ 1      + (1|ID) + (1|cell), data = d, control = my_control)
  m_tar <- lmer(sca_resp ~ logT_c + (1|ID) + (1|cell), data = d, control = my_control)
  a <- anova(lmer(sca_resp ~ logT_c + (1|ID),            data = d, control = my_control, REML = FALSE),
             lmer(sca_resp ~ logT_c + (1|ID) + (1|cell), data = d, control = my_control, REML = FALSE))
  data.frame(group = lab, n = nrow(d),
             `ICC raw` = round(f(m_raw), 3),
             `ICC controlling target` = round(f(m_tar), 3),
             `LRT chisq` = round(a$Chisq[2], 1),
             p = format.pval(a$`Pr(>Chisq)`[2], digits = 3, eps = 1e-16),
             check.names = FALSE)
}

sat_icc <- rd('all_saturation_data.csv') %>%
  filter(!is.na(sat_response), !is.na(targetSat), !is.nan(imageID),
         ID %in% unique(df_comp$ID)) %>%
  mutate(cell = paste(ID, imageID))
m_sat_icc <- lmer(sat_response ~ 1 + (1|ID) + (1|cell), data = sat_icc, control = my_control)
v <- as.data.frame(VarCorr(m_sat_icc))

kable(bind_rows(
  icc_cell(df_comp, "boundary scaling, compliant"),
  icc_cell(df %>% filter(p_compliance != "compliant"), "boundary scaling, non-compliant"),
  data.frame(group = "saturation task (benchmark)", n = nrow(sat_icc),
             `ICC raw` = round(v$vcov[v$grp=="cell"]/(v$vcov[v$grp=="cell"]+v$vcov[v$grp=="Residual"]), 3),
             `ICC controlling target` = NA, `LRT chisq` = NA, p = NA, check.names = FALSE)),
  caption = "Image-specific reliability: 0 would mean responses carry no memory for the individual scene")

resp_desc <- df_comp %>%
  summarise(M = round(mean(sca_resp), 3), SD = round(sd(sca_resp), 3),
            p10 = round(quantile(sca_resp, .10), 3), p90 = round(quantile(sca_resp, .90), 3),
            `% at floor` = round(100*mean(sca_resp <= 1.02), 1))
kable(resp_desc, caption = "Where compliant responses sit on the 1.000-1.500 wheel")
cat(sprintf("mean within-participant SD of the response: %.3f (a constant responder would be ~0)\n",
            mean((df_comp %>% group_by(ID) %>% summarise(s = sd(sca_resp), .groups="drop"))$s)))

## -----------------------------------------------------------------------------
surp_uni_all <- df %>% filter(!is.na(response_surp)) %>% distinct(ID, imageID, .keep_all = TRUE)
mdl_comp_surp <- lmer(response_surp ~ p_compliance + (1|ID) + (1|imageID),
                      data = surp_uni_all, control = my_control)
print(summary(mdl_comp_surp)$coefficients)

sm_cs <- surp_uni_all %>% group_by(ID) %>% summarise(m = mean(response_surp), .groups = "drop")
SESOI_cs <- 0.60 * sd(sm_cs$m)
cat(sprintf("\nSESOI (d = 0.60) = %.4f Likert units\n", SESOI_cs))
if (requireNamespace("bayestestR", quietly = TRUE))
  print(bayestestR::equivalence_test(mdl_comp_surp, range = c(-SESOI_cs, SESOI_cs)))

## -----------------------------------------------------------------------------
sat_ctl <- rd('all_saturation_data.csv') %>%
  filter(!is.na(sat_response), !is.na(targetSat), !is.nan(imageID),
         ID %in% unique(df_comp$ID)) %>%
  mutate(tar_c = as.numeric(targetSat - mean(targetSat)))

m_sat <- lmer(sat_response ~ tar_c + (1 + tar_c | ID) + (1 | imageID),
              data = sat_ctl, control = my_control)
b_sat <- fixef(m_sat)[["tar_c"]]; se_sat <- sqrt(diag(vcov(m_sat)))[["tar_c"]]

per_sat <- sat_ctl %>% group_by(ID) %>% filter(n() > 5) %>%
  summarise(b = coef(lm(sat_response ~ targetSat))[2], .groups = "drop")
per_sca <- df_comp_cor %>% group_by(ID) %>%
  summarise(b = coef(lm(log(sca_resp) ~ log(sca_tar)))[2], .groups = "drop")

kable(data.frame(
  task = c("saturation (with feedback)", "boundary scaling (no feedback)"),
  `tracking slope` = c(round(b_sat, 3), round(1 + fixef(mdl_final)[["logT_c"]], 3)),
  `participants above 0.5` = c(sprintf("%d of %d", sum(per_sat$b > .5), nrow(per_sat)),
                               sprintf("%d of %d", sum(per_sca$b > .5), nrow(per_sca))),
  check.names = FALSE),
  caption = "Same wheel, same people, same session: can they track a magnitude?")

cat(sprintf("saturation slope vs veridical(1): t = %.2f ; vs zero: t = %.2f\n",
            (b_sat - 1)/se_sat, b_sat/se_sat))
cat(sprintf("median saturation trials per participant: %.0f\n", median(table(sat_ctl$ID))))

## -----------------------------------------------------------------------------
cd_rt <- df %>% filter(cd_setSize != "0", !cd_timeout, !is.na(cd_RT), cd_accuracy == 1)

kable(cd_rt %>% group_by(`set size` = cd_setSize) %>%
        summarise(n = n(), M = round(mean(cd_RT), 3), SD = round(sd(cd_RT), 3),
                  median = round(median(cd_RT), 3), .groups = "drop"),
      caption = "Change-detection RT in seconds, correct non-timeout trials")

mdl_cdrt <- lmer(log(cd_RT) ~ cd_setSize + (1 | ID) + (1 | imageID),
                 data = cd_rt, control = my_control)
print(summary(mdl_cdrt)$coefficients)
cat(sprintf("\n-> responses at load 4 were %.1f%% slower than at load 2\n",
            100 * (exp(fixef(mdl_cdrt)[["cd_setSize4"]]) - 1)))

pw <- cd_rt %>% group_by(ID, cd_setSize) %>% summarise(m = mean(cd_RT), .groups = "drop") %>%
  tidyr::pivot_wider(names_from = cd_setSize, values_from = m)
print(t.test(pw[["4"]], pw[["2"]], paired = TRUE))

## -----------------------------------------------------------------------------
rt_row <- function(v, task, note = "") {
  v <- v[!is.na(v)]
  data.frame(task = task, n = length(v), M = round(mean(v), 2), SD = round(sd(v), 2),
             median = round(median(v), 2), note = note)
}
sat_rt  <- rd('all_saturation_data.csv')
surp_rt <- rd('all_surp_data.csv')
mrt_rt  <- rd('all_mrt_data.csv')
vviq_rt <- rd('all_vviq_data.csv')

kable(bind_rows(
  rt_row(cd_rt$cd_RT, "change detection (correct)", "3 s deadline"),
  rt_row(sat_rt$sat_RT, "saturation adjustment",
         sprintf("4 s deadline; %.1f%% at it", 100*mean(sat_rt$sat_RT >= 3.99, na.rm = TRUE))),
  rt_row(surp_rt$RT, "surprise judgement",
         sprintf("6 s deadline; %.1f%% at it", 100*mean(surp_rt$RT >= 5.99, na.rm = TRUE))),
  rt_row(c(mrt_rt$RT1, mrt_rt$RT2), "mental rotation (per item)", "3 min per set, self-paced"),
  rt_row(vviq_rt$RT, "VVIQ (per item)", "not time-limited")),
  caption = "Response times in seconds. Boundary scaling is absent: never stored.")

