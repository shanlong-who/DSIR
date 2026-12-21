---
title: 使用 DSIR 和 Quarto 生成国家卫生概况报告
description: 离线生成报告，更换国家和年份，并通过 DSIR 联网获取 WHO 数据。
output: rmarkdown::html_document
---

## 先看一份报告

[查看四国示例](https://shanlong-who.github.io/dsir-country-profile/zh/)，选择菲律宾。切换 **Latest available**（各指标最新年份）和 **Common year**（共同年份）。前者显示每项指标最近一次估计，后者把五项指标对齐到 2024 年。只有概览表会随之变化。

每份英文报告展示两项疫苗接种覆盖率、五岁以下儿童死亡率、新生儿死亡率和结核病发病率。用浏览器即可阅读。

四国示例使用以下两个来源的数据。分享节选内容时，请保留[数据来源、署名和使用条款](https://shanlong-who.github.io/dsir-country-profile/data.html)。

- **疫苗接种覆盖率和儿童死亡率**来自联合国儿童基金会数据仓库（UNICEF Data Warehouse）。前者采用 WHO 与 UNICEF 联合估计的国家免疫接种覆盖率（WUENIC），后者采用联合国儿童死亡率估算机构间小组（UN IGME）的估计值，适用 [CC BY 3.0 IGO](https://creativecommons.org/licenses/by/3.0/igo/)。
- **结核病发病率**来自世界银行的世界发展指标（WDI），原始来源为 WHO《全球结核病报告》。WDI 仅提供点估计。请参阅 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 和[世界银行数据集使用条款](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets)。

## 准备项目

[下载 Quarto 模板](https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip)，解压后在 RStudio 中打开 `dsir-country-profile.Rproj`。先安装 R 和 Quarto。首次使用时，在联网状态下打开 R 控制台，运行以下命令。

<!-- chunk:1 -->

## 离线生成报告

打开 `country-profile.qmd`，点击 **Render**。默认的菲律宾报告使用项目自带数据，无需安装 DSIR。打开 `outputs/country-profile.html` 查看结果。再次渲染会覆盖同名文件。

## 更换国家和年份

替换文档顶部的参数，再次渲染。项目自带菲律宾（PHL）、老挝（LAO）、越南（VNM）和朝鲜（PRK）2015 至 2025 年的快照。

<!-- chunk:2 -->

如需按国家和年份单独命名文件，在 RStudio 的终端中进入项目根目录，运行以下命令。

<!-- chunk:3 -->

## 联网查询其他国家

联网查询前，在 R 控制台运行 `install.packages("DSIR")`，从 CRAN 安装或更新 DSIR。本示例使用 DSIR 1.0.0。从 `DSIR::who_countries$iso3` 中选择国家代码。联网后，在终端中试试泰国。

<!-- chunk:4 -->

联网模式通过 `gho_data()` 的 `backend = "legacy"` 选项查询 WHO GHO，将报告保存到 `outputs/live/`。估计值可能与项目自带的示例不同。解读差异前，请核对各来源的指标定义、日期和人群分组。请求失败会停止渲染，请留意已有文件的生成日期。

## 理解缺失和区间

查看老挝 2015 至 2025 年的完整示例。麻疹疫苗第二剂接种覆盖率（MCV2）在 2015 和 2016 年缺失，数据源记录的 2017 年估计值为 0%。因此，趋势线从 2017 年的零点开始，前两年留空。

在朝鲜示例中，WDI 没有提供所选期间的结核病发病率估计，因此共同年份选项不可用。不能根据缺失值推断发病水平。死亡率图中的阴影表示 UN IGME 提供的区间。

## 保存可复现的快照

联网渲染会保留项目自带的示例。第一条命令会重新联网查询并保存本地快照。第二条命令用这份快照离线生成报告。

<!-- chunk:5 -->

请将 CSV 文件和对应的 SHA-256 校验文件一起保存在 `data/local/`。脚本会阻止覆盖已有快照。从 **Sources & data** 记录数据提供方、指标代码、国家、年份范围和获取日期。请单独引用软件。

示例数据的许可仅适用于模板随附的数据。请勿把自行获取的 GHO 快照和基于这些数据生成的报告放入公开下载包。分享前，请另行核对相应的数据使用条款。

## 你是怎样生成报告的？

欢迎[分享使用经验](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)，说明你是用随附示例生成报告，还是用 DSIR 获取了数据。请勿上传本地快照或非公开报告。分享完全自愿。GitHub 议题和用户名都会公开。收录案例需要你另行授权。
