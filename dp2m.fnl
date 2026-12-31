;; ============================================================================
;; dp2m.fnl — 精简构建配置（sigma-dp2m-cfw）
;;
;; 用法：把本文件放到仓库根目录（和 Cargo.toml 同一层），然后
;;         cargo run --release -- build
;;       构建器会优先读 dp2m.fnl，没有才回退到 dp2m.example.fnl。
;;
;; 本文件 = 官方 example 配置，但把「成像」之外的东西基本都关了。
;; 每一处开关都写了怎么改回去。
;; ============================================================================

;; ── 1. 保留哪几类成像风格 ───────────────────────────────────────────────────
;; kind 取值：:quattro :mono :reversal :negative :bw :sd-lut :fp :duotone
;; 改 false 就是整类不编进菜单（也就省下对应的 flash）。
(local KEEP
  {:negative true    ;; 负片：Portra / Ektar / Gold / Vision3 / 黑白纸基等
   :bw       true    ;; 黑白
   :mono     false   ;; True Mono（只用 Foveon 顶层）
   :reversal false   ;; 反转片
   :quattro  false   ;; 从 Quattro 移植过来的模式
   :fp       false   ;; 从 fp / BF 移植过来的模式
   :sd-lut   false   ;; 自定义 3D LUT（LUT1.BIN..LUT8.BIN）
   :duotone  false}) ;; 双色调

;; 单个 film 不想在菜单里看到，就把它加进来，例如 {:velvia-50 true}。
;; （需要具体 slug 时，先跑一次全量构建，构建日志里会打印 films 列表。）
(local HIDDEN {})

;; 「Auto」给每支负片配的相纸：负片->彩色相纸，黑白->暗房纸。
;; 保留原样即可；某支片没在这里出现就用默认。
(local PAPERS
  {:portra-400 :portra-endura :portra-800 :portra-endura :portra-800-p2 :portra-endura
   :gold-200 :ektacolor-edge :ektar-100 :supra-endura :verita-200d :endura-premier
   :vision3-250d :kodak-2393 :vision3-200t :kodak-2393 :pro-400h :crystal-archive
   :ilford-hp5-plus :neutral-fiber :fuji-acros-100 :selenium-tone})

(local HIDDEN_OR_OFF
  (fn [slug kind]
    (and (not (. HIDDEN slug)) (or (. KEEP kind) false))))

{:firmware "data/DP2MV105.bin"  ;; DP1M 用 DP1MV104.bin，DP3M 用 DP3MV102.bin
 :out-dir  "out"
 :pack     "data/filmpack.bin"
 :verify   true
 :version  "2.02"               ;; EOS+X3F 版：高于 EOS 2.01 / PTP 2.00 / 原厂 1.05，输出 DP2MV202.bin

 ;; ── 2. 胶片清单（按上面的 KEEP 过滤）─────────────────────────────────────
 :films (collect [_ f (ipairs dp2m.films)]
          (values f.slug {:enabled (HIDDEN_OR_OFF f.slug f.kind)
                          :paper   (. PAPERS f.slug)}))

 ;; ── 3. M5（成像/色彩处理器）参数：这些是画质参数，不是功能开关，保留 ────
 :m5 {:grain-scale  1.0
      :halo-scale   1.0
      :grain-levels [18 32 52]    ;; 低 / 中 / 高（颗粒）
      :halo-levels  [44 96 180]   ;; 低 / 中 / 高（光晕）
      :neg-mask {:base [244 168 108] :dmax [16 12 8]} ;; C-41 原始负片遮罩
      :bw-black-point :display    ;; :display（0 为纯黑）| :print（按相纸 Dmax）
      :sd-lut-defaults {:grain 24
                        :grain-profile :negative
                        :halo 64
                        :halo-tint :crimson}}

 ;; ── 4. M6M（主控 UI/菜单）功能开关：精简的重点在这里 ────────────────────
 :m6m {:iso50  true     ;; 保留 ISO 50（几乎不占空间，属于拍摄能力）
       :bkt5   false    ;; 关：5 帧包围曝光。要就改 true
       :doom   false    ;; 关：DOOM 及其 WAD 支持
       :eos-tether true  ;; 开：编译 Canon EOS 0x91xx 联机模拟（约 20 KB flash）
                         ;;     USB 身份伪装 Canon EOS 5D Mark II（04A9:3199），
                         ;;     默认 USB=EOS，菜单为 EOS / PTP / MSC
       :peaking-threshold 44   ;; 峰值对焦阈值（越小越灵敏）
       :zebra-threshold   242  ;; 斑马纹阈值，约 95% IRE
       :min-shutter-q16 [0x0005AAAA 0x00040000 0x00050000 0x00060000
                          0x00070000 0x00080000 0x00090000]
       ;; 关：全部构图网格叠层（逐个显式 false，和 README 的 :diagonal false 同一写法）。
       ;; 想全部恢复就把 false 改成 true。
       :grids (collect [_ g (ipairs dp2m.grids)] (values g.slug false))}

 ;; ── 5. 直接写 SD 卡（cargo run --release -- stage）─────────────────────
 :sd {:mount   "E:/"      ;; Windows 上改成你 SD 卡的盘符
      :package true       ;; 生成 DP2MV202.bin（机内 Setup > Firmware Update 用）
      :firm    false      ;; 不生成 Firm.bin（M5 调试镜像是给恢复用的）
      :c78     false}}    ;; 不生成 C78FRM.bin（M6M 应急刷机镜像）
