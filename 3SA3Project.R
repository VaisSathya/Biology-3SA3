library(dplyr)
library(readr)
library(ggplot2)
library(broom)

tumor <- read_csv("tumor.csv")

tumor_summary <- tumor %>%
  arrange(ID, Day) %>%
  group_by(ID) %>%
  mutate(
    rate.change = if_else(
      is.na(lag(Size)),
      NA,
      (Size / lag(Size))^(1 / (Day - lag(Day))) - 1
    )
  ) %>%
  summarise(
    Days             = list(Day),
    Sizes            = list(Size),
    mean_size        = mean(Size, na.rm = TRUE),
    max_size         = max(Size, na.rm = TRUE),
    min_size         = min(Size, na.rm = TRUE),
    total_change     = last(Size) - first(Size),
    n_Days           = n(),
    avg_daily_change = weighted.mean(rate.change, w = Day - lag(Day), na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(Group = as.factor(floor(ID / 100)))


tumor_group_summary<- tumor_summary%>%
  group_by(Group)%>%
  summarise(
    group_avg = mean(avg_daily_change, na.rm=TRUE)
  )

# Hypothesis 1 
tcDrug<-t.test(avg_daily_change ~ Group, data = tumor_summary%>%filter(Group=="1" | Group=="2"))
tcRadiation<-t.test(avg_daily_change ~ Group, data = tumor_summary%>%filter(Group=="1" | Group=="3"))
tcDrugRadiation<-t.test(avg_daily_change ~ Group, data = tumor_summary%>%filter(Group=="1" | Group=="4"))

# Hypothesis 2
tDrugRadiation<-t.test(avg_daily_change ~ Group, data = tumor_summary%>%filter(Group=="2" | Group=="3"))

# Figures

## Figure 1: looking at raw growth
print(ggplot(tumor)
      + aes(Day, Size, group=ID, color=Grp)
      + geom_line(alpha=0.5)
      + geom_point(alpha=0.5)
      + scale_y_log10()
      + scale_color_viridis_d(option = "C")
      +labs(y="Tumor Growth (log scale)")
      )

## Figure 2: mice daily growth rate by group

print(ggplot(tumor_summary)
      + aes(Group, avg_daily_change)
      + geom_boxplot()
      + scale_x_discrete(labels=c("Control", "Drug", "Radiation", "Drug+Radiation"))
      +labs(y="Mean Daily Growth Rate")
)

## Figure 3: use lm function which runs t-test, so that we can visualize
H1<-lm(avg_daily_change~Group, data=tumor_summary)
check_model(H1) 

print(tidy(H1, conf.int=TRUE)
      |> select(term, estimate, conf.low, conf.high)
      )

## Figure 4: use lm function which runs t-test, so that we can visualize
H2<-lm(avg_daily_change~Group, data = tumor_summary%>%filter(Group=="2" | Group=="3"))
check_model(H2)

print(tidy(H2, conf.int=TRUE)
      |> select(term, estimate, conf.low, conf.high)
)

## Figure 5: confidence intervals for H1 from t-tests

ttestCI<- data.frame(
  comparison=c("Control-Drug", "Control-Radiation", "Control-Drug+Radiation"),
  estimate=c(tidy(tcDrug)$estimate, tidy(tcRadiation)$estimate, tidy(tcDrugRadiation)$estimate),
  conf.low=c(tcDrug$conf.int[1],tcRadiation$conf.int[1], tcDrugRadiation$conf.int[1]),
  conf.high=c(tcDrug$conf.int[2],tcRadiation$conf.int[2], tcDrugRadiation$conf.int[2])
)


print(ggplot(ttestCI)
      +aes(estimate, comparison)
      +geom_pointrange(aes(xmin=conf.low, xmax=conf.high))
      +labs(x="Difference in mean daily growth rate (95% CI)", y=NULL)
)

## Figure 6: confident intervals for H2 from t-tests

ttestCI2<- data.frame(
  comparison=c("Drug-Radiation"),
  estimate=tidy(tDrugRadiation)$estimate,
  conf.low=tDrugRadiation$conf.int[1],
  conf.high=tDrugRadiation$conf.int[2]
)

print(ggplot(ttestCI2)
      + aes(estimate, comparison)
      +geom_pointrange(aes(xmin=conf.low, xmax=conf.high))
      +labs(x="Difference in mean daily growth rate (95% CI) between Drug and Radiation",y=NULL)
      )
