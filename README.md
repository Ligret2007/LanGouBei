# 懒狗背 LangoBei

**开源 · 离线 · 无广告**

高三生做的英语背单词 App。打开就能学，词库和学习记录都留在本机。

[**下载 v3.0.0**](https://github.com/Ligret2007/LanGouBei/releases/tag/v3.0.0) · [Android APK](https://github.com/Ligret2007/LanGouBei/releases/download/v3.0.0/LangoBei-v3.0.0.apk) · [iOS IPA](https://github.com/Ligret2007/LanGouBei/releases/download/v3.0.0/LangoBei-v3.0.0.ipa)

| 懒狗背 | 高三生的 Vibe Coding | 免费、0 广告、离线可用 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/promo-01.jpg" width="230" alt="懒狗背 LangoBei"> | <img src="docs/screenshots/promo-02.jpg" width="230" alt="高三生的 Vibe Coding"> | <img src="docs/screenshots/promo-03.jpg" width="230" alt="免费、0 广告、离线可用"> |

| 源码和词库开源 | 手机正面 | iOS 原生液态玻璃 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/promo-04.jpg" width="230" alt="应用源码和词库已在 GitHub 开源"> | <img src="docs/screenshots/promo-05.jpg" width="230" alt="懒狗背手机正面"> | <img src="docs/screenshots/promo-06.jpg" width="230" alt="iOS 26 原生液态玻璃底栏"> |

## 翻卡、选熟悉度、继续背

在「知新」先看单词，想一想它的意思。轻点卡片或下方的「显示释义」按钮，按词性查看释义，再选熟悉度进入下一张。每组最多抽取 20 个待学词，已掌握的词和错题本里的词会跳过普通出词。

| 看单词 | 翻卡评分 | 接着背下一词 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/flow-front.png" width="230" alt="单词卡正面"> | <img src="docs/screenshots/flow-rating.png" width="230" alt="释义与三色评分按钮"> | <img src="docs/screenshots/flow-next.png" width="230" alt="下一张单词卡"> |

### 怎么算掌握

| 点哪个按钮 | 掌握进度 | 错题本 |
| --- | --- | --- |
| 不认识 | 中断连续「认识」 | 加入错题本 |
| 模糊 | 中断连续「认识」 | 保持当前状态 |
| 认识 | 记一次「认识」；「知新」作答超过 3 秒时，掌握进度按「模糊」记 | 复习错题时移出错题本 |
| 确定认识 | 直接标为「已掌握」；这个按钮只在还没有记录的词上显示 | 若在错题本中，一并移出 |

同一个词最近三次都记为「认识」，才会标为「已掌握」。中间有一次「模糊」或「不认识」，就要重新攒够连续三次。已掌握的词如果再次加入错题本并在复习中记为「模糊」或「不认识」，也会失去已掌握状态。「知新」从换到当前词开始计时，翻面继续计时。「反思」按所选按钮记录掌握进度，没有 3 秒限制。

### 错题怎么回来

- **加入方式** 作答选「不认识」会自动加入。也可以在单词卡下方或查词详情里点「加入错题本」，无需作答。
- **穿插复习** 「知新」每完成 5 张普通卡，如果错题本有可复习的词，就插入 1 张错题卡。同一个错题在本轮最多插入一次。
- **集中复习** 「反思」每组最多抽取 20 个错题，只需选「认识」或「不认识」。选「认识」立即移出错题本，选「不认识」留到之后复习。在「知新」的错题卡上点「认识」也会移出，即使这次超过 3 秒。
- **手动移出** 可以从错题本列表或单词详情手动移出。移出只改变错题本状态，已有掌握进度会保留。移出的词如果属于当前词库且尚未掌握，可以在之后的「知新」普通卡里再次出现。

## 开源词库，也能背自己的单词

内置两套高考词库，分别收录 3014 和 3540 个词，还有四级、六级、雅思和考研词库。打开「更多 → 词库」，可以切换词库，也可以导入自己的 JSON 词单或导出词库。

[高考词库文件](assets/words_gaokao.json) · [自定义词库格式](docs/词库格式.md) · [ECDICT 数据许可](THIRD-PARTY-NOTICES.md)

## 随手查词，回头复习

- **搜索** 输入单词、前缀或常见词形，查看音标与释义。查到的词也能直接加入错题本。
- **学习记录** 「量化」显示连续学习天数、今日正确率、掌握进度和最近七天的表现。使用高考词库时还可查看考试倒计时，学习记录可在「更多」中导出。

<img src="docs/screenshots/android-quant-crop.png" width="260" alt="连续学习、正确率和七天学习记录">

## 翻卡动效与 iOS 原生液态玻璃

新版界面配有淡蓝紫图标、首次引导和翻卡动画。iOS 26 及以上的卡片、按钮和底栏采用原生液态玻璃。翻面时评分按钮分开，选完再合拢。新词出现后，白色流星掠过玻璃卡片。Android 采用纯色卡片和三色评分按钮。

| iOS | Android |
| :---: | :---: |
| <img src="docs/screenshots/ios-study.png" width="230" alt="iOS 原生液态玻璃界面"> | <img src="docs/screenshots/android-study.png" width="230" alt="Android 学习界面"> |

[MIT 许可证](LICENSE) · [历次更新](CHANGELOG.md)
