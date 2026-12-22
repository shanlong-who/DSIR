---
title: "用 R 绘制第一张卫生指标图"
description: "先用练习数据离线作图，再用 WHO 数据绘制麻疹疫苗接种覆盖率趋势图。"
output: rmarkdown::html_vignette
---

先跟着一个小例子画出第一张图，再到下面按任务查函数。函数名后面有一对括号，里面可以填写参数。例如，`area = "PHL"` 表示选择菲律宾。英文引号告诉 R，`"PHL"` 是一段文字。

## 先画出第一张图

1. 在新的 R 会话中从 CRAN 安装 DSIR，只需安装一次。这张图需要 DSIR 1.0.0 或更高版本。每次启动 R 时运行 `library(DSIR)`，继续前请先核对已安装的版本。

<!-- chunk:1 -->

2. 把下面整段代码复制到控制台运行。这些数字是练习数据，安装完成后可以离线运行。`<-` 把右边的结果保存到左边的名字里。

<!-- chunk:2 -->

表格每行对应一年。`summary()` 会告诉你有哪些年份、有没有缺失值。在 RStudio 中，图会出现在 Plots（绘图）窗口。

3. 图画好后，可以保存为 PNG 图片。`getwd()` 会显示文件保存在哪个文件夹。

<!-- chunk:3 -->

4. 接着试试真实数据。这一步需要联网。`MCV2` 是 WHO GHO 的麻疹疫苗第二剂覆盖率指标代码。`area` 填国家代码，`year_from` 和 `year_to` 指定从哪年到哪年。这里使用 xMart 的菲律宾数据。画图前先确认三年各有一个可用估计值。如果代码停止，请查看 `coverage` 中的原因。用 `dsir_citation()` 生成数据引用。

<!-- chunk:4 -->

想查函数的完整用法，可以在控制台输入 `?gho_data`。如果 R 提示找不到 DSIR 的函数，先运行 `library(DSIR)`，再用 `packageVersion("DSIR")` 核对版本号。要把多个国家和指标整理成报告，可接着读[国家趋势矩阵教程](country-trend-matrix.html)。

## 查询 WHO 全球卫生观察站数据

GHO 是 WHO 全球卫生观察站。一般先找指标代码，再选国家、年份，以及需要的人群分组。首次下载需要联网。重复查询可参阅[离线读取和批量续传](data-snapshots.html#offline-gho)。

以下 GHO 和 SDG 示例中的 `year` 需要 DSIR 1.1.2 或更高版本。用 `year = 2024` 或 `year = c(2015, 2020, 2024)` [指定年份](DSIR.html#select-years)。用 `year_from` 和 `year_to` 指定含首尾两年的范围时，请省略 `year`。

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `gho_indicators()` | 按关键词找指标。试试 `gho_indicators(search = "measles")`，然后从结果里找到要用的指标代码。 用 `gho_indicators("SDGSUICIDE", backend = "both")` 可同时查询两个目录。同码按来源分别列出，xMart 在前。下载数据时传入所选行的后端。 |
| `gho_info()` | 按准确代码对照两个目录。指定 `area` 或 `year` 可查覆盖情况，用 `details = TRUE` 下载观测并检查可用年份。 |
| `gho_download()` | 传入代码或含 `indicator_code` 的表。用 `year` 为整个批次指定年份。先看 `batch$status`，再用 `batch$data`。用 `gho_download(batch)` 重试失败项。需跨会话续传时，下载前设好 `checkpoint` 目录，重启后按原条件加 `resume = TRUE` 继续。 |
| `gho_dimensions()` | 查看某个指标的分组或地区类型有哪些可选值。例如 `gho_dimensions("MCV2", dimension = "SpatialDimType")`。 |
| `gho_data()` | 用 `area` 和 `year` 筛选单个指标的地区和年份。用 `clean = FALSE` 保留原始字段。固定来源后用 `cache = "prefer"` 复用数据，`"only"` 离线读取。结核病发病率、MCV2 或 DTP3 可用 `check_freshness = TRUE` 核对，也可指定 `backend = "release"` 和 `release` 直接读取[官方发布](ghe-xmart.html)。 |
| `gho_clean()` | 整理手头已有的 GHO 原始表。用 `gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)` 保留更多细节。 |
| `gho_has_data()` | 快速检查筛选条件下有没有记录。例如 `gho_has_data("MCV2", area = "PHL", year = 2024)`。请求失败时返回 `NA`。 |
| `gho_count()` | 统计符合条件的记录数。例如 `gho_count("MCV2", area = "PHL", year = 2024)`。同一年可能有多个人群分组，所以记录数可能多于年份数。 |
| `gho_coverage()` | 按地区列出年份范围、实际年份数和记录数。下载不完整时不返回汇总。例如 `gho_coverage("MCV2", area = c("PHL", "LAO"), year = 2020:2024)`。 |
| `gho_last_updated()` | 查询数据源报告的更新时间。用 `gho_last_updated("MCV2", diagnostics = TRUE)` 同时查看查询状态。 |

## 查询 WHO 死亡和疾病负担估计

GHE 是 WHO 全球卫生估计。比较前先确认国家、年份、死因、度量、性别和年龄组。

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `ghe_causes()` | 搜索死因。试试 `ghe_causes(search = "diabetes")`，从结果中找到死因代码。 |
| `ghe_dimensions()` | 查看一个维度有哪些可用选项。例如 `ghe_dimensions("measure")` 会列出可以请求的度量。 |
| `ghe_data()` | 默认下载 GHE 长表。`clean = TRUE` 返回 DSIR 表，加上 `keep_dimensions = TRUE` 可保留单位、人口等字段。例如 `ghe_data("PHL", year = 2021, sex = "TOTAL", age = "TOTAL", cause = 0, measure = "deaths")`。死因代码 0 表示全死因。 |
| `ghe_download()` | 从 DSIR 1.1.2 起，可[按死因批量下载](DSIR.html#batch-downloads)。第一个参数填死因代码。查看 `batch$status`，用 `ghe_download(batch)` 重试失败项。不要把死因总数与其中的分项相加。 |
| `ghe_coverage()` | 查看选定死因和人群有哪些年份的数据。例如 `ghe_coverage("PHL", sex = "TOTAL", age = "TOTAL", cause = 0)`。 |
| `ghe_clean()` | 把已有的 GHE 结果整理成 DSIR 通用格式。用 `ghe_clean(estimates, keep_dimensions = TRUE)` 保留性别、年龄组和单位等字段。 |

## 查询联合国可持续发展目标数据

一个 SDG 指标可能包含几套不同的统计数据。查询时用 `series` 指定要下载的那一套。

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `sdg_goals()` | 列出各项目标。设 `include_children = TRUE` 可同时查看具体目标。 |
| `sdg_targets()` | 列出具体目标。设 `include_children = TRUE` 可同时查看对应指标。 |
| `sdg_indicators()` | 按关键词查找指标。例如 `sdg_indicators(search = "mortality")`。 |
| `sdg_areas()` | 列出联合国使用的地理区域代码。括号内不用填参数。 |
| `sdg_dimensions()` | 查看某个指标的人群分组代码和名称。例如 `sdg_dimensions("3.6.1", include_attributes = TRUE)` 也会列出单位等属性的代码。 |
| `sdg_coverage()` | 按地区和系列查看年份范围及记录数。例如 `sdg_coverage("3.6.1", area = "PHL", year = c(2015, 2020))` 可以帮你选系列。 |
| `sdg_data()` | 下载观测。例如 `sdg_data("3.6.1", area = "PHL", series = "SH_STA_TRAF", year = 2020)` 获取道路交通伤害死亡率。一次查询请选择 ISO3 或联合国 M49 中的一种地区代码。 |
| `sdg_download()` | 从 DSIR 1.1.2 起，可[按指标批量下载](DSIR.html#batch-downloads)。查看 `batch$status`，用 `batch$items` 检查各指标是否包含相同序列。用 `sdg_download(batch)` 重试失败项。 |
| `sdg_clean()` | 整理已有的 SDG 原始表。设 `keep_dimensions = TRUE` 和 `keep_metadata = TRUE` 可保留人群分组、单位等字段。 |
| `sdg_last_updated()` | 查询数据库整体的更新时间。括号内不用填参数。某个系列可能有自己的更新时间。 |

## 核对和整理数据

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `as_dsir_data()` | 把已经符合 DSIR 清洗格式的表转换为 DSIR 数据对象。查清列名和数据类型后，用 `as_dsir_data(table)` 转换。 |
| `bind_indicators()` | 把几个清洗好的表按行叠起来。例如 `bind_indicators(a, b)`。比较数据前仍需核对指标和单位。 |
| `dsir_metadata()` | 查看已记录的数据来源、查询条件和清洗过程。例如下载完成后查看 `dsir_metadata(mcv2)$sources`。 |
| `dsir_citation()` | 离线引用有取数记录的数据、快照或批次。用 `dsir_citation(batch, format = "table")` 生成来源表。请核对缺失信息，另用 `citation("DSIR")` 引用软件。 |
| `dsir_check_coverage()` | 逐个检查国家和年份。例如 `dsir_check_coverage(mcv2, "PHL", 2022:2024)`。可以分清有可用值、记录有但值缺失、没有匹配记录、请求失败和需要核查。 |
| `dsir_profile()` | 查看单个指标的有效回答和同一地区同一年内的多条记录。用 `who_areas` 查会员国及其他地区。年份一致仍需核对口径。 |
| `print()` | 快速预览清洗后的表和它的基本信息。试试 `print(clean)`，或直接输入表名。 |
| `summary()` | 查看覆盖范围、人群分组和缺失值。试试 `summary(clean)`。 |
| `iso3_to_m49()` | 把三字母国家代码转为联合国 M49 代码。例如 `iso3_to_m49("PHL")`。 |
| `m49_to_iso3()` | 把联合国 M49 代码转为三字母国家代码。例如 `m49_to_iso3("608")`。 |
| `iso3_to_region()` | 根据 ISO3 代码查 WHO 区域，不区分大小写。用 `iso3_to_region("phl", long = TRUE)` 可得到区域全称。 |

包里也自带一些数据。直接输入 `who_countries` 可以查看国家名称和代码。`wpro_cty`、`afro_cty`、`amro_cty`、`emro_cty`、`euro_cty`、`searo_cty` 和 `pic_cty` 可以用来选择区域。`gho_catalog`、`ghe_catalog` 和 `sdg_catalog` 是带日期的代码目录。`who_std_pop` 提供年龄标准化用的权重。

## 计算卫生指标

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `aarr()` | 计算平均年下降率。用 `100 * aarr(2019:2023, c(100, 94, 93, 87, 85), ci = TRUE)` 可得到以百分比表示的趋势及其 95% 置信区间。每年提供一个值。 |
| `age_standardize()` | 计算直接年龄标准化率。按相同的年龄组顺序填写事件数 `count`、人口数 `pop` 和标准权重 `stdpop`。`per` 指定每多少人口，`ci = TRUE` 可计算区间。 |
| `life_table()` | 编制时期寿命表。`age` 填各年龄组的起始年龄，`mx` 填对应的每人年死亡率。需要时指定 `sex`。输出的 `ex` 是各年龄的剩余预期寿命。 |
| `geomean()` | 求几何平均数。例如 `geomean(c(0.6, 0.8, 0.95))`。需要加权时用 `w`。 |

## 推算趋势并评估目标

DSIR 1.1.0 引入了六个核心函数。1.1.1 新增 `dsir_preflight()`、`dsir_sensitivity()` 和下表中的汇报选项。跟着[推算教程](projections.html)从 GitHub 安装 1.1.2，用模拟死亡率查看历史修订的影响，再用疫苗接种率比较两个时间窗。

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `dsir_preflight()` | 在拟合前检查年份、取值范围和基线值。从 `issues` 查看哪些问题会阻止分析。 |
| `dsir_trend()` | 逐条估计历史趋势。用 `by` 指定分组列，推算前先查看 `diagnostics`。 |
| `dsir_project()` | 在指定情景下，将原始、对数或 logit 尺度的趋势延伸到目标年份。结果不含预测区间。 |
| `dsir_target()` | 自定义目标，或用 `dsir_target("3.2.1")` 选择 2030 年各国五岁以下儿童死亡率目标。 |
| `dsir_assess()` | 分别将最新值和目标年数值与阈值比较。用 `digits` 检查舍入影响，用 `summary(x, compact = TRUE)` 查看存在失守风险的组数。 |
| `required_aarr()` | 计算降至指定上限所需的最低年均下降率。上限须为正数。`required_aarr(30, 25, 6)` 的结果乘以 100 即为百分数。 |
| `dsir_compare()` | 分开查看修订历史数据和延长分析时期的影响。用 `x$table` 和 `plot(x, type = "revision")` 对比三次评估。 |
| `dsir_sensitivity()` | 将各个命名情景与第一个情景比较。在共同可评估的序列中统计达标判断的变化，单独报告可评估范围的变化。 |

## 制作图表、地图和报告表格

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `plot()` | 给 DSIR 数据画图。`type = "trend"` 画时间趋势，`type = "compare", year = 2024` 比较同一年。如果比较数据里有中国和菲律宾，用 `country_order = c("CHN", "PHL")` 可以把两国依次排到最上面。`repel = TRUE` 让数值标签错开，`label_last = TRUE` 只标趋势序列的最后一个有效值。 |
| `dsir_map()` | 用 sf 绘制同一年的各国指标。例如 `dsir_map(mcv2, year = 2024, type = "point", download = "allow")`。允许下载时，默认在画图时每隔七天检查一次更新。用 `auto_refresh = FALSE` 关闭检查，或用 `download = "never"` 完全离线绘图。见[地图示例](visualizing-indicators.html)。 修复默认关闭。仅对有权修改的自备边界使用 `repair = TRUE`。 |
| `dsir_map_cache()` | 离线检查本地地图文件。用 `dsir_map_cache("PHL")` 查看菲律宾的边界和中心坐标。校验通过的文件仍可能过时。 |
| `dsir_map_status()` | 用 `dsir_map_status("PHL")` 检查国界，或用 `dsir_map_status(region = "WPR", type = "both")` 检查全区。点检查默认下载详细边界。只查坐标时设 `type = "point", spatial = FALSE`。不改缓存。 |
| `dsir_map_update()` | 只更新选定的地图文件，无需绘图。例如 `dsir_map_update(c("PHL", "LAO"), type = "point")`。请逐个核对更新状态。更新失败的地区保留旧文件。 |
| `theme_dsi()` | 给 ggplot 图加上 DSIR 样式。在绘图代码后写 `+ theme_dsi(base_size = 12)`。 |
| `theme_dsi_facet()` | 调整分面图的样式。在带多个面板的图后加 `+ theme_dsi_facet()`，可用 `base_size` 调整字体。 |
| `ggpie()` | 画饼图。已有脚本可以继续用 `DSIR::ggpie(table, "category", "value")`，用 `.label = FALSE` 可以关掉标签。新项目可以用 [ggforma](https://github.com/shanlong-who/ggforma) 的 `ggforma::ggpie(table, "category", "value")`，把后两个参数换成实际列名。 |
| `scale_x_dsi_col()` | 横向条形图的数值轴是 x 时，在图后加 `+ scale_x_dsi_col()`，让条形贴着轴起画。 |
| `scale_y_dsi_col()` | 纵向柱状图的数值轴是 y 时，在图后加 `+ scale_y_dsi_col()`，让柱子贴着轴起画。 |
| `dsi_flextable_defaults()` | 为当前 R 会话中新建的 flextable 设置 DSIR 样式。建表前可运行 `dsi_flextable_defaults(font_size = 11)`。 |

DSIR 的饼图函数以后只做兼容性维护和错误修复。`theme_dsi()` 和 `theme_dsi_facet()` 两个主题继续维护。

## 保存数据和核对更新

| 函数 | 什么时候用、怎么用 |
| --- | --- |
| `snapshot()` | 将表达式的结果保存到本地 RDS 文件。设 `refresh = TRUE` 重新执行。传入完整批次，某项失败时会保留旧文件。单独传入 `batch$data` 会丢失批次信息。 |
| `data_snapshot()` | 把原始数据和查询条件一起保存下来。例如 `data_snapshot(raw, file = "old.rds")`。GHO 和 SDG 传入原始表，GHE 传入 `ghe_data()` 的结果。 |
| `compare_snapshots()` | 比较同一来源、同一筛选条件的两次取数。用 `compare_snapshots("old.rds", "new.rds")` 查看新增、消失和修订的记录。 |

## 你用 DSIR 做了什么？

欢迎用公开示例[分享使用经验](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)。分享完全自愿。GitHub 议题和用户名都会公开。收录案例需要你另行授权。
