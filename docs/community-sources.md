# 社区源测试记录

## 2026-12-02 复测与新增

- 共核对 43 个社区接口地址与备用地址。原有九个社区源均返回目录和搜索结果，继续使用原地址。360、红牛、虎牙、无尽、魔都至少有一条抽样线路解码通过。极速、光速、金鹰、火狐本轮所抽线路未通过播放，源站目录仍可访问。
- 新增 [iKun](https://ikunzyapi.com/)，接口抽样返回约 67,900 条混合记录，电影分类、搜索和两部影片的实际短时解码通过。
- 新增 Internet Archive 的[默片](https://archive.org/details/silent_films)和[动画](https://archive.org/details/animationandcartoons)合集，目录分别返回 3,519 和 16,382 条记录，均通过搜索和实际短时解码。合集之间可能重复。
- [厂长](https://changzhang.tv/help/app)通过短时播放抽测，父分类会重复返回子分类内容，留待目录适配后再评估。新浪、速播、量子、暴风和百度云的抽样线路未通过本机解码。非凡只有部分样本通过。
- 数量为接口当次返回的目录记录。播放验证只覆盖抽样影片的启动和短时解码。

测试于 2026-11-15，使用本机实际网络与名为 MuxiPlayer 的原生请求程序。检查目录、中文搜索、影片详情、HLS 清单及视频分片。加入默认列表的七个源还通过应用所用 libmpv 的短时解码，识别到 H.264 视频和 AAC 音轨，播放位置超过 0.5 秒。

每源抽样一部《肖申克的救赎》。失败源另抽近期内容复测。记录代表本次抽样，整库影片、长片连续播放与其他网络的可用性仍取决于源站。

## 加入默认列表

| 社区源 | API | 本次结果 |
| --- | --- | --- |
| 360 | <https://360zy.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过。服务商新域名 `360zyzz.com` 也返回同一片库，合并为一个默认源 |
| 红牛 | <https://www.hongniuzy2.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |
| 极速 | <https://jszyapi.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |
| 光速 | <https://api.guangsuapi.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |
| 无尽 | <https://api.wujinapi.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |
| 虎牙 | <https://www.huyaapi.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |
| 火狐 | <https://hhzyapi.com/api.php/provide/vod/> | 目录、搜索、分片、解码通过 |

升级会补充这些默认接口。已保存的同地址接口、名称和关闭状态予以保留。在“管理媒体源”中可关闭任一默认源。

## 暂缓内置的接口

| 社区源 | API | 本次结果 |
| --- | --- | --- |
| 量子 | <https://cj.lziapi.com/api.php/provide/vod/> | 目录、搜索和详情可读，两轮抽样 HLS 均返回 404 |
| 飞速 | <https://www.feisuzyapi.com/api.php/provide/vod/> | TLS 连接失败 |
| 非凡 | <https://cj.ffzyapi.com/api.php/provide/vod/> | 目录、搜索和详情可读，两轮抽样媒体返回 403 |
| 暴风 | <https://bfzyapi.com/api.php/provide/vod/> | 目录、搜索和详情可读，两轮抽样 HLS 均返回 404 |
| 百度云 | <https://api.apibdzy.com/api.php/provide/vod/> | 目录、搜索和详情可读，两轮抽样媒体返回 403 |
| 索尼 | <https://suoniapi.com/api.php/provide/vod/> | 目录可读，搜索返回“暂不支持搜索”纯文本 |
| 闪电 | <https://sdzyapi.com/api.php/provide/vod/> | 目录可读，搜索返回“暂不支持搜索”纯文本 |
| 卧龙 | <https://collect.wolongzy.cc/api.php/provide/vod/> | TLS 连接失败 |
| ikun | <https://ikunzyapi.com/api.php/provide/vod/> | TLS 连接失败 |
| 天空 | <https://api.tiankongapi.com/api.php/provide/vod/> | 目录请求出现重定向错误 |
| U酷 | <https://api.ukuapi.com/api.php/provide/vod/> | TLS 连接失败 |

## 接口线索

API 线索来自社区源列表与服务商帮助页，实际结果由上述独立测试确定。[社区接口列表](https://github.com/cms-player/vod-source/blob/main/source.json)、[360 官网](https://360zy.com/)、[量子帮助](https://lzizy.net/index.php/help.html)、[红牛帮助](https://hongniuzy.com/index.php/help)、[暴风帮助](https://bfzy.tv/index.php/help.html)。

## 2026-11-17 观影站点核查

网站线索来自用户指定的 Jeffern 项目及作者后续的 Joyflix 站点配置，LibreTV 演示地址来自当前项目 README。本次新增独立 WebKit 入口，并复用现有七个 CMS 源进行聚合浏览。实现使用平台 API 与幕汐自身代码。[Jeffern 参考项目](https://github.com/King-JH484/LibreTV-MoonTV-Mac-Objective-C)、[Joyflix 当前站点配置](https://github.com/jeffernn/Joyflix-Mac-Objective-C/blob/main/Joyflix/Home/HLHomeViewController.m)、[LibreTV 项目](https://github.com/LibreSpark/LibreTV)、[用户提供的接口讨论](https://github.com/LibreSpark/LibreTV/discussions/652)。

| 内置入口 | 地址 | 本次核查 |
| --- | --- | --- |
| 可可影视 | <https://www.kkys20.com/> | HTTP 200，影视主页 |
| OmoFun | <https://omofun.in/> | HTTP 200，动漫主页 |
| 注视影视 | <https://gaze.red/> | HTTP 200，影视主页 |
| 爱迪影视 | <https://adys.tv/> | HTTP 200，影视主页 |
| CCTV 直播 | <https://tv.cctv.com/live/> | HTTP 200，直播主页 |
| LibreTV 演示站 | <https://tv.bagiinlink.eu.org/> | HTTP 502，保留项目公布的入口并显示实时状态 |
| 鹿院 Emby | <https://dongman.theluyuan.com/> | `System/Info/Public` 返回有效服务器 ID 与版本，登录资格以站方为准 |
| Jellyfin 官方演示 | <https://demo.jellyfin.org/stable/> | `System/Info/Public` 返回有效服务器 ID 与版本，供测试媒体演示 |

HTTP 检查覆盖网页与公共接口，逐片和长片播放仍需分别验证。旧参考中的 `omofun2.xyz` 返回加载占位页，`jagcys.com` 返回停放内容，部分旧域名返回 404、TLS 错误或超时。网络列表中的 `emby.plusmedia.site` 返回 HTML 停放页，Xeton 两个接口超时。默认入口采用上述已核对地址。

同日使用名为 `MuxiPlayer` 的原生检测进程复测全部 17 个观影 / 接口入口，13 个在线，可可、爱迪和红牛出现连接超时，LibreTV 演示站返回 HTTP 502。普通检测进程可读取上述三个入口，进程与网络路径会影响结果。界面保留逐站状态，自动优选依据当次本机检测。既有播放源直连分流继续沿用。

公益服指北、终点站公告、LibreTV 和 Jeffern / Joyflix 项目页列入资讯区，作为开通条件与地址变更的查阅入口。参考项目 README 记录过内置 Emby 因滥用停用，公益服的开放状态以运营方当前公告为准。[公益服指北](https://wiki.freeembyguide.eu.org/)、[终点站公告](https://t.me/s/embypub)。

## 2026-11-18 分类、数量与新增源

光速本机的 67 项是已缓存内容；API 当次返回混合内容总数 118,596，电影父分类仅 1 项，连同 8 个电影子分类共 38,301 条。父分类不包含子分类，逗号合并分类也无效，因此分别分页并去重。极速、虎牙、金鹰的 1 是电视剧、2 才是电影，魔都电影为 7；应用改用分类名称和父子关系。以上是当日源站记录数，非独立影片数或长期保证。[光速 API](https://api.guangsuapi.com/api.php/provide/vod/?ac=list)。

本版原生分类取数实测光速首批载入 201 项，电影类总数为 45,401 条；此范围还包含独立的纪录片等电影分类。

金鹰（混合目录 118,582 条）与魔都（91,939 条）加入默认列表：《肖申克的救赎》准确搜索、详情、HLS / 分片与应用 libmpv 实际解码通过，分别识别 720p / 1080p 视频及音轨，播放超过 0.5 秒。[金鹰 API 说明](https://www.jinyingzy.com/index.php/help)、[魔都 API 说明](https://www.mdzyapi.com/)。

人人影视相关旧播放域名本机出现 TLS 错误或超时；可达的 yyets.org / renren.to 提供搜索与资源链接，未确认可直接播放的目录接口，本版不内置为播放源。[人人影视使用指南](https://www.yyets.org/guide)。Jeffern 参考实现使用 WKWebView 加载站点并注入页面控制，幕汐继续复用 WebKit 播放网站，CMS 和私人媒体库沿用 libmpv。[参考实现](https://github.com/King-JH484/LibreTV-MoonTV-Mac-Objective-C/blob/main/JeffernMovie/Home/HLHomeViewController.m)。
