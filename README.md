# Idris2 太空射击游戏 - 嵌入式游戏引擎

基于Idris2的形式化验证嵌入式游戏引擎，目标平台为Arduino Due。

## 项目概述

本项目使用Idris2的依赖类型系统和定理证明能力，开发一个经过形式化验证的太空射击游戏。游戏运行在Arduino Due上，通过SPI驱动OLED显示屏，使用摇杆控制飞船。

### 关键特性

- **形式化验证**: 碰撞检测算法在Idris2中被证明是正确的（完备性和可靠性）
- **类型安全**: 所有游戏实体的边界都带有类型级别的证明，确保不会越界
- **状态机**: 游戏状态（开始/运行/结束）通过依赖类型保证合法转换
- **嵌入式友好**: 针对内存受限的微控制器优化，使用C代码生成

## 硬件要求

### 必需组件
- Arduino Due (SAM3X8E ARM Cortex-M3)
  - *注意: Arduino Due使用ARM架构，非AVR。如需AVR架构支持，可切换到Arduino Uno配置*
- 128x64 SPI OLED显示屏 (SSD1306控制器)
- 双轴模拟摇杆模块
- 面包板和跳线

### 硬件连接

#### SPI OLED (SSD1306)
| OLED引脚 | Arduino Due引脚 |
|----------|----------------|
| VCC      | 3.3V           |
| GND      | GND            |
| SCK      | ICSP SCK / D76 |
| MOSI     | ICSP MOSI / D75|
| CS       | D52            |
| DC       | D9             |
| RST      | D8             |

#### 摇杆模块
| 摇杆引脚 | Arduino Due引脚 |
|----------|----------------|
| VCC      | 3.3V           |
| GND      | GND            |
| VRx      | A0             |
| VRy      | A1             |
| SW       | D2             |

## 软件架构

```
┌─────────────────────────────────────────────────────┐
│                  Idris2 层                          │
│  ┌──────────┐  ┌────────────┐  ┌───────────────┐   │
│  │  类型定义│  │  碰撞检测  │  │  游戏状态机   │   │
│  │  (证明)  │  │   (证明)   │  │  (依赖类型)   │   │
│  └──────────┘  └────────────┘  └───────────────┘   │
│         │            │                  │          │
│         └────────────┼──────────────────┘          │
│                      ↓                             │
│              HAL (FFI绑定)                         │
│         ┌───────────┐    ┌───────────┐            │
│         │ OLED 驱动 │    │ 摇杆输入  │            │
│         └───────────┘    └───────────┘            │
└──────────────────────┬─────────────────────────────┘
                       │ Idris2 → C 代码生成
                       ↓
┌─────────────────────────────────────────────────────┐
│                     C/C++ 层                        │
│  ┌─────────┐  ┌────────────┐  ┌────────────────┐   │
│  │ Idris   │  │   HAL      │  │  Arduino 主函数│   │
│  │ 运行时 │  │  实现      │  │                │   │
│  └─────────┘  └────────────┘  └────────────────┘   │
└──────────────────────┬─────────────────────────────┘
                       │ PlatformIO 构建
                       ↓
              Arduino Due 固件
```

## 目录结构

```
k99/
├── idris/                          # Idris2 源代码
│   ├── Game/
│   │   ├── Types.idr              # 游戏类型定义（带证明）
│   │   ├── Collision.idr          # 碰撞检测与证明
│   │   ├── Physics.idr            # 物理与边界管理
│   │   └── State.idr              # 游戏状态机
│   ├── HAL/
│   │   ├── OLED.idr               # OLED FFI绑定
│   │   └── Joystick.idr           # 摇杆FFI绑定
│   ├── Main.idr                   # 主入口
│   ├── ProofTests.idr             # 证明测试
│   └── space-shooter.ipkg         # Idris2包配置
├── include/                        # C头文件
│   ├── idris_runtime.h            # Idris运行时接口
│   ├── idris_hal_oled.h           # OLED HAL接口
│   └── idris_hal_joystick.h       # 摇杆HAL接口
├── src/                            # C/C++实现
│   ├── main.cpp                   # Arduino主入口
│   ├── idris_runtime.c            # Idris运行时（嵌入式版本）
│   ├── hal_oled.cpp               # OLED HAL实现
│   └── hal_joystick.c             # 摇杆HAL实现
├── idris-generated/                # Idris2生成的C代码
├── scripts/                        # 构建脚本
│   ├── build_idris.py             # PlatformIO预构建脚本
│   └── generate_idris_stub.py     # Idris2不可用时的桩代码生成
├── test/                           # 测试
│   └── test_collision.c           # 碰撞检测单元测试
├── platformio.ini                  # PlatformIO配置
├── build.bat / build.sh           # 构建脚本
├── upload.bat                      # 上传脚本
└── monitor.bat                     # 串口监控脚本
```

## 形式化验证说明

### 碰撞检测的正确性证明

在 [Game/Collision.idr](file:///d:/桌面/biaozhu/abiaozhu/k99/idris/Game/Collision.idr) 中，我们证明了：

1. **可靠性 (Soundness)**: `collisionSound`
   - 如果碰撞检测返回 `True`，则两个边界框确实在X和Y轴上都重叠

2. **完备性 (Completeness)**: `collisionComplete`
   - 如果两个边界框在X和Y轴上都重叠，则碰撞检测返回 `True`

3. **对称性**: `collisionSymmetric`
   - `Collides a b → Collides b a`

### 边界不变量

在 [Game/Types.idr](file:///d:/桌面/biaozhu/abiaozhu/k99/idris/Game/Types.idr) 中，`Point` 和 `BoundingBox` 类型携带证明：

```idris
record Point where
    constructor MkPoint
    x : Nat
    y : Nat
    0 xInBounds : x `LT` ScreenWidth   -- 编译期证明x坐标在边界内
    0 yInBounds : y `LT` ScreenHeight  -- 编译期证明y坐标在边界内
```

这意味着任何创建的 `Point` 都不可能越界，除非使用不安全的操作。

### 状态机的正确性

在 [Game/State.idr](file:///d:/桌面/biaozhu/abiaozhu/k99/idris/Game/State.idr) 中，`GameState` 是一个依赖类型：

- `StartState` 只包含最高分
- `PlayingState` 包含玩家、子弹、敌人、分数和生命，并要求 `lives > 0`
- `GameOverState` 包含最终分数和是否新纪录的标记

合法的状态转换由 `Transition` 类型定义，确保游戏不会从非法状态转换。

## 构建说明

### 前提条件

1. **PlatformIO** (必需)
   ```bash
   pip install platformio
   ```

2. **Idris2** (推荐，用于形式化验证)
   - 从 https://www.idris-lang.org/ 下载安装
   - 或使用包管理器: `brew install idris2` (macOS), `pacman -S idris2` (Arch)

   *注意: 如果没有安装Idris2，构建系统会使用C语言实现的桩代码，该代码与Idris2规范完全一致，但不提供编译期证明检查。*

### 构建步骤

#### Windows
```cmd
:: 构建
build.bat due           :: 针对 Arduino Due
build.bat uno           :: 针对 Arduino Uno (AVR)

:: 上传
upload.bat

:: 监控串口
monitor.bat
```

#### Linux/macOS
```bash
# 构建
./build.sh due          # 针对 Arduino Due
./build.sh uno          # 针对 Arduino Uno (AVR)

# 上传
pio run -e due -t upload

# 监控
pio device monitor -e due
```

### 直接使用 PlatformIO

```bash
# 安装依赖
pio lib install

# 构建
pio run -e due

# 上传
pio run -e due -t upload

# 监控
pio device monitor -e due -b 115200
```

## 游戏玩法

1. **开始界面**: 显示 "SPACE SHOOTER" 和最高分，按开火键开始
2. **游戏中**:
   - 摇杆左右控制飞船左右移动
   - 摇杆上下控制飞船上下移动
   - 按开火键（摇杆下压）发射子弹
   - 击毁敌人获得100分
   - 敌人到达底部损失一条生命
   - 生命为0时游戏结束
3. **游戏结束**: 显示最终分数，按开火键返回开始界面

## 交叉编译说明

### ARM架构 (Arduino Due)

PlatformIO会自动使用 `arm-none-eabi-gcc` 交叉编译器。构建标志在 `platformio.ini` 中配置：

```ini
[env:due]
platform = atmelsam
board = due
framework = arduino
build_flags =
    -std=gnu99
    -DARDUINO_SAM_DUE
```

### AVR架构 (Arduino Uno)

如需AVR架构支持，使用 `uno` 环境：

```bash
pio run -e uno
```

### Idris2 C代码生成

Idris2使用C后端生成代码：

```bash
cd idris
idris2 --codegen C -o spaceshooter Main.idr
```

生成的C代码位于 `idris/build/exec/`，构建脚本会自动复制到 `idris-generated/` 目录。

## 验证证明

要验证Idris2证明是否正确：

```bash
cd idris

# 类型检查所有模块（验证证明）
idris2 --check Main.idr

# 运行证明测试
idris2 --exec main ProofTests.idr
```

如果所有证明正确，类型检查将通过。否则，Idris2会报告类型错误。

## 运行C单元测试

```bash
cd test
gcc -I../include test_collision.c -o test_collision
./test_collision
```

## 常见问题

### Q: 没有Idris2可以构建项目吗？

可以。构建脚本会检测Idris2是否存在，如果不存在，会生成一个C语言桩代码实现，该实现完全遵循Idris2的规范。但这样就失去了编译期形式化验证的能力。

### Q: 为什么Arduino Due不是AVR架构？

Arduino Due使用的是Atmel SAM3X8E ARM Cortex-M3处理器，而不是AVR。如果需要AVR目标，可以使用Arduino Uno配置 (`-e uno`)。`platformio.ini` 中已包含两种配置。

### Q: 内存不足怎么办？

Idris2生成的代码可能需要较多内存。可以：
1. 减少 `MaxBullets` 和 `MaxEnemies` 的值
2. 使用更简单的图形
3. 在 `idris_runtime.c` 中增大 `HEAP_SIZE`

### Q: OLED不显示内容？

1. 检查接线是否正确
2. 检查OLED是否为SPI接口（有些是I2C）
3. 调整CS/DC/RST引脚定义
4. 检查OLED地址（有些使用0x3C，有些使用0x3D）

## 许可证

本项目中的代码可自由使用和修改。

## 参考

- [Idris2 官方文档](https://idris2.readthedocs.io/)
- [PlatformIO 文档](https://docs.platformio.org/)
- [Adafruit SSD1306 库](https://github.com/adafruit/Adafruit_SSD1306)
- [C代码生成后端](https://github.com/idris-lang/Idris2/blob/main/docs/source/tutorial/cg.rst)
