---
title: "WHO xMart 与全球卫生估计"
output: rmarkdown::html_document
---

<!-- chunk:1 -->

## 选择 GHO 数据来源

显式指定 `backend = "xmart"` 或 `backend = "legacy"` 可固定服务。两者都有可能修订历史估计值。不能用 xMart 系统提交时间或 legacy 时间戳的先后来判断数据属于哪一版发布。全球卫生估计（GHE）始终使用 xMart。构建教程时，下列联网示例仅展示代码，不执行。

查询年度国家估计值时，默认的 `backend = "auto"` 会为以下六项指标选择 legacy。需要指定 `spatial_type = "country"` 或提供 ISO3 国家代码。指定的地区必须全部属于 `who_countries`，且不能设置分层筛选条件。这项公共服务选择规则依据 2026 年 12 月 19 日的比较结果制定。选择提示会给出当时的依据，后续下载仍需单独核验。 用 `dsir_metadata(x)$query` 查看实际后端 `actual_backend`、规则版本 `policy_id` 及优先选择 legacy 的原因 `policy_reason`。

| 指标 | GHO 代码 | 选择依据 |
| --- | --- | --- |
| 结核病发病率 | `MDG_0000000020` | WHO《2026 年全球结核病报告》 |
| 麻疹疫苗第二剂、百白破疫苗第三剂 | `MCV2`、`WHS4_100` | WHO/UNICEF WUENIC 2025 年修订版 |
| 婴儿、五岁以下儿童和新生儿死亡率 | `MDG_0000000001`、`MDG_0000000007`、`WHOSIS_000003` | UNICEF SDMX 发布的 UN IGME 估计值 |

其他自动查询先查 xMart。只有确认目录中缺少该代码或整个指标的观测数为零，且筛选条件兼容时，才尝试 legacy。请求失败、筛选结果为空或覆盖不完整均不会触发切换。DSIR 不会混用来源填补缺口。

未设置分层筛选时，同一国家同一年也可能返回多行。设置 `keep_dimensions = TRUE`，先查看性别、年龄等分层，再选取合计值。对于包含 `DIM_PUBLISH_STATE_CODE` 的 xMart 表，DSIR 仅接受 `PUBLISHED` 记录。这个字段也无法识别发布版本。筛选下载结果后，仍可用 `dsir_metadata(x)$result` 区分原始请求失败与成功但无匹配记录的情况。

如果 DSIR 警告某些记录仅能靠省略的维度区分，请用 `keep_dimensions = TRUE` 重新清洗原始数据。如果仅有年份无法准确表达观测期，请用 `keep_metadata = TRUE` 查看 `time_detail`，再比较各年数据。

本文代码与英文版共用；数据源的代码、字段名和返回标签保持原样。首次使用请先阅读 [DSIR 入门](DSIR.html)。

请求成功后仍要核对地区覆盖。2026 年 12 月 19 日查询 xMart 已发布的 `NCDMORT3070` 数据时，即使不限定地区，也没有 `COK`、`MHL`、`NIU`、`NRU`、`PLW` 和 `TUV` 的观测记录。跨国比较时应标明这些缺口，不能将缺失的估计值当作零死亡率。

## 查询 GHO 代码并保留命名维度

<!-- chunk:2 -->

公共目录提供已发布的数据路径和指标标识。宽表保存命名维度和数值度量组；长表保存明确的维度类型与成员配对。DSIR 将两种结构映射为已有的原始字段。`gho_clean()` 默认保留 15 列；可选的命名字段保留类别含义，可选元数据保留单位及行级 `provider` 字段。

GHO 原始观测包含 `Provider` 列和 `who_provenance` 属性。即使会话选项后来改变，缺失标签仍按已记录的数据服务查询。无法确定来源的导入数据保持 `NA`。维度位置可能不同于旧版 `Dim1`–`Dim3`，建议使用命名筛选条件。

xMart 目录与旧版目录包含的代码和发布版本可能不同。未知代码会触发警告，不会替换成相似代码。GHO 查询函数（包括更新时间查询）均接受 `backend`；显式参数优先于 `DSIR.who_backend`，但不会修改该选项。未设置选项时使用 auto。auto 模式的关键词检索只查询 xMart。使用 `gho_indicators(backend = 'legacy')` 可以查看旧版独有代码；旧版在线目录请求失败时会使用带有采集日期的内置目录。查询代码、维度、行数、覆盖范围和数据时，应使用同一个后端。

用 `gho_indicators("SDGSUICIDE", backend = "both")` 可同时查询两个目录。同码按来源分别列出，xMart 在前。下载数据时传入所选行的后端。

自动回退会发出警告，并在结果的 `who_provenance` 属性中记录 `requested_backend`、实际 `backend` 和 `fallback_reason`，行数和有无数据的标量结果也包含这些信息。回退保留已知 WHO ISO3／区域代码及年份筛选，但不会转换命名或位置维度，也不会转换 M49／原生地区代码。这些筛选会阻止回退，不会被丢弃。维度查询仅允许 `SpatialDim`、`SpatialDimType`、`TimeDim` 和 `TimeDimType` 自动回退。使用服务特有的约定时，请显式固定后端。缺少时间戳不会触发切换。每次调用都会重新检查选择条件。

<!-- chunk:3 -->

查询成功但没有匹配观测时，会显示提示信息；此时 `gho_has_data()` 返回 `FALSE`，`gho_count()` 返回 `0L`。请求或解析失败时会警告，返回空表或 `NA`。xMart 目录中的未知代码会触发警告。旧版服务返回 HTTP 404 时，会先小规模查询目录，再判断指标是否不存在；目录查询失败不能证明指标不存在。请求和解析失败均不会触发自动回退。

## 查询 GHE 可选值

<!-- chunk:4 -->

官方年份和性别参考表较小。地理列表使用最新年份、全死因、全年龄、男女合计的观测；年龄和死因列表使用按 ISO3 排序的第一个可用 WHO 会员国的一小部分数据，避免对整个数据库进行高成本分组。这些列表用于探索，实际选择的覆盖范围应通过 `ghe_coverage()` 核实。部分观测中的年龄代码没有对应的官方标签，其标签保持缺失。

死因的 `level`、`cause_group`、`rankable` 和 `single_cause` 来自数据提供方。数据源没有发布父级代码字段，分组代码不能视作父级代码。不要把某层级的合计与其下级类别再次相加。

## 下载指定度量

<!-- chunk:5 -->

计数的单位是死亡人数或年数；率以每 10 万人为单位；占比为百分比。计数保留已发布的不确定性区间。API 未提供率和占比的区间，DSIR 不会通过计算补齐缺失界限。

年龄为 `TOTAL` 的率是粗率，选定五岁年龄组得到的是年龄别率。不同年龄汇总组可能重叠，不能把所有返回年龄组相加作为总数。

`measure = NULL` 将所有支持的度量分别作为行返回，因此原始行数与最终长表行数不同。覆盖范围统计的是原始观测数。所有筛选条件均为 `NULL` 的请求会被拒绝；超过一百万条原始行时，需要缩小筛选范围，或显式设置 `DSIR.who_max_rows`。较大的筛选条件在内部通过带文本请求体的 POST 发送。

## 可复现下载与估计修订

<!-- chunk:6 -->

参考数据缓存在内存中保存，十分钟后失效。`snapshot()` 仅写入你指定的路径。GHE 新版本可能修订历史年份：WHO 于 2026 年发布的 2023 年估计值，与旧版 2021 年发布数据不能直接视为可比。DSIR 使用 `DEX_CMS/GHE_FULL`，而非旧版 `GHE_FULL_FOCUS` 或 `GHE_FULL_DD` 视图。

## WHO 2026 标准人口

从 DSIR 0.11.0 开始，`who_std_pop` 使用 WHO 2026 标准人口。官方表包含截至 `85+` 的 18 个年龄组。四舍五入后的百分比合计为 100.02，DSIR 将其归一化至 100。`std_million` 是按比例放大到一百万的数值型人数，不作整数舍入。

<!-- chunk:7 -->

原来的标准人口对象已被替换。使用权重前，应将观测年龄归并到已发布的年龄组；本包没有提供 `0-4` 或 `85+` 内部更细的划分。来源：[WHO/HSA/DDA/GHE/2026.4，第 6 页表 1](https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/ghe2023_who_standard_population.pdf)。

## 核对 GHO 数据是否与 WHO 官方发布一致

下载国家级结核病发病率（`"MDG_0000000020"`）时，设置 `check_freshness = TRUE`。DSIR 会用 [WHO 官方结核病估计数据](https://www.who.int/teams/global-tuberculosis-programme/data) 核对国家、年份、估计值和不确定性区间的上下界。你选中的历史年份也会逐条比对。

<!-- chunk:8 -->

`verified` 表示所选记录与官方数据一致。 `mismatch` 表示有的国家年份缺失、多出，或数值不同。 `unverified` 表示检查未能完成，或这次请求超出支持范围。DSIR 会提示核对结果，仍返回原来所选数据源的记录。

儿童免疫接种指标可与 WHO/UNICEF 国家免疫接种覆盖率估计（WUENIC）核对。按国家、年份比较百分比。GHO 的 `MCV2` 对应 `IM_MCV2`（各国推荐年龄），`WHS4_100` 对应 `IM_DTP3`（12 至 23 月龄）。请参阅 [WHO/UNICEF 方法说明](https://www.who.int/publications/m/item/WUENIC_notes)，区分估计值与行政报告的接种人数。

<!-- chunk:9 -->

这项试验性核验适用于不分层的年度国家数据。不能把缺失的估计值当成零。报告前请查看参照版本、核验日期和具体差异。离线工作可参阅[缓存与续传教程](data-snapshots.html#offline-gho)。

## 直接读取官方发布数据

若要直接使用项目组发布的估计值，请在 `gho_data()` 或 `gho_download()` 中显式指定试验性后端 `backend = "release"`。自动选择不会使用该后端。仅支持不分层的年度国家估计值，每批只选择一个项目。指标检索和维度查询仍使用 GHO 目录。这里不能同时设置 `check_freshness = TRUE`，该选项用于将 GHO 下载结果与参照数据比较。

<!-- chunk:10 -->

发布版本年份和观测年份含义不同。固定版本会校验源文件的 SHA-256 摘要。UNICEF SDMX 地址相同，文件却可能会随新版发布而变化。若无法取得匹配文件，DSIR 会报告失败，不会替换成其他版本或 GHO 服务。如需发布方当前提供的序列，可选 `"gtb-latest"` 或 `"wuenic-latest"`。请一并保存发布元数据与观测值。设置 `checkpoint` 续传时必须固定版本。离线缓存可以读取之前的下载结果，无法发现新的发布。

下一步：[卫生指标可视化](visualizing-indicators.html)。
