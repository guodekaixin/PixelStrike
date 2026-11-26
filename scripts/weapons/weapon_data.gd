class_name WeaponData
extends Resource
## 武器数据表（.tres）。每把武器一个资源文件，武器逻辑只读这里。
## 改装系统接口预留：后续配件 = 在此数据上做修正生成变体，不改核心代码。

@export var weapon_name: String = "武器"
@export var damage: float = 25.0          ## 单发基础伤害
@export var fire_rate: float = 5.0        ## 发/秒
@export var mag_size: int = 12            ## 弹匣容量
@export var reserve_start: int = 48       ## 开局备弹
@export var reserve_max: int = 96         ## 备弹上限（补给/商店用，M2+）
@export var spread_deg: float = 1.0       ## 腰射散布半角（度）
@export var reload_time: float = 1.2      ## 换弹耗时（秒）
@export var pellets: int = 1              ## 1 = 单弹丸；霰弹枪 > 1
@export var bullet_range: float = 100.0   ## 弹丸最大射程（米）
@export var falloff_start: float = 30.0   ## 超过此距离伤害线性衰减
@export var recoil_kick: float = 0.8      ## 每发视角上抬（度）
@export var auto_fire: bool = true        ## true = 按住连发；false = 半自动
