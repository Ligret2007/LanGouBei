# 懒狗背 LangoBei

**开源 · 离线 · 无广告**

高三生做的英语背单词 App。打开就能学，词库和学习记录都留在本机。

[**下载 v3.0.0**](https://github.com/Ligret2007/LanGouBei/releases/tag/v3.0.0) · [Android APK](https://github.com/Ligret2007/LanGouBei/releases/download/v3.0.0/LangoBei-v3.0.0.apk) · [iOS IPA](https://github.com/Ligret2007/LanGouBei/releases/download/v3.0.0/LangoBei-v3.0.0.ipa)

## 翻卡、选熟悉度、继续背

在「知新」先看单词，再轻点卡片查看按词性排列的释义。选「不认识」「模糊」或「认识」，就进入下一张。不认识的词会收进错题本，之后可以到「反思」里集中复习。

| 看单词 | 翻卡评分 | 接着背下一词 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/flow-front.png" width="230" alt="单词卡正面"> | <img src="docs/screenshots/flow-rating.png" width="230" alt="释义与三色评分按钮"> | <img src="docs/screenshots/flow-next.png" width="230" alt="下一张单词卡"> |

## 开源词库，也能背自己的单词

内置两套高考词库，分别收录 3014 和 3540 个词，还有四级、六级、雅思和考研词库。打开「更多 → 词库」，可以切换词库，也可以导入自己的 JSON 词单或导出词库。

[高考词库文件](assets/words_gaokao.json) · [自定义词库格式](docs/词库格式.md) · [ECDICT 数据许可](THIRD-PARTY-NOTICES.md)

## 随手查词，回头复习

- **搜索** 输入单词、前缀或常见词形，查看音标与释义。查到的词也能直接加入错题本。
- **错题本** 在「反思」里重新背不熟的词，认识后可移出。
- **学习记录** 「量化」显示连续学习天数、今日正确率、掌握进度和最近七天的表现。使用高考词库时还可查看考试倒计时，学习记录可在「更多」中导出。

<img src="docs/screenshots/android-quant-crop.png" width="260" alt="连续学习、正确率和七天学习记录">

## 翻卡动效与 iOS 原生液态玻璃

新版界面配有淡蓝紫图标、首次引导和翻卡动画。iOS 26 及以上的卡片、按钮和底栏采用原生液态玻璃。翻面时评分按钮分开，选完再合拢。新词出现后，白色流星掠过玻璃卡片。Android 采用纯色卡片和三色评分按钮。

| iOS | Android |
| :---: | :---: |
| <img src="docs/screenshots/ios-study.png" width="230" alt="iOS 原生液态玻璃界面"> | <img src="docs/screenshots/android-study.png" width="230" alt="Android 学习界面"> |

[MIT 许可证](LICENSE) · [历次更新](CHANGELOG.md)
