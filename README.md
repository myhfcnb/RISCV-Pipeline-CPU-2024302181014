# SCCPU FPGA 子项目说明

`sccpu-fpga` 是 `plcpu_sim` 的 FPGA 适配版本，保留了 RV32I 五级流水 CPU 的核心结构，同时增加了板级顶层、简单存储映射 IO 和数码管显示逻辑。

当前这份 FPGA 目录已经实现对齐，CPU 核心控制语义以 `plcpu_sim` 版本为准，FPGA 目录只保留板级封装和调试接口差异。

---

## 目录结构

```text
sccpu-fpga/
└─ sccpu_fpga/
   ├─ source/
   │  ├─ SCCPU.v                 # FPGA 版 CPU 顶层，内部实例化 rvsccpu
   │  ├─ ctrl.v                  # 控制单元
   │  ├─ ctrl_encode_def.v       # 全局控制编码定义
   │  ├─ alu.v                   # ALU
   │  ├─ EXT.v                   # 立即数扩展
   │  ├─ NPC.v                   # Next PC 计算
   │  ├─ PC.v                    # PC 寄存器
   │  ├─ RF.v                    # 寄存器堆，额外提供调试读口
   │  ├─ imem.v                  # 指令 ROM
   │  ├─ tb_rvsccpu.v            # 命令行/ModelSim 仿真 testbench
   │  ├─ Test_30_Instr.dat       # 默认指令镜像
   │  ├─ fpga.mpf                # ModelSim 工程文件
   │  ├─ constraints/
   │  │  └─ Nexys4DDR_CPU.xdc    # FPGA 约束文件
   │  └─ FPGATop/
   │     ├─ RVSCCPU_Top.v        # FPGA 板级顶层
   │     ├─ MIO_BUS.v            # RAM / IO 地址译码
   │     ├─ dm.v                 # 数据存储器
   │     ├─ clk_div.v            # 分频时钟
   │     ├─ Multi_CH32.v         # 调试数据显示选择
   │     └─ seg7x16.v            # 16 位数码管驱动
```

---

## 设计概览

CPU 核心仍然是典型五级流水：

```text
IF -> ID -> EX -> MEM -> WB
```

核心 RTL 与根目录参考实现保持一致，主要特征如下：

- 支持 RV32I 基本整数指令子集。
- 使用 IF/ID、ID/EX、EX/MEM、MEM/WB 四级流水寄存器。
- 处理 `load-use` 冒险。
- 支持 MEM->EX、WB->EX、WB->MEM 数据前递。
- 分支和跳转在 EX 级决定，并对前级进行冲刷。

和原内容相比，FPGA 版保留了两个板级调试相关接口：

- `reg_sel`：选择要观察的寄存器编号。
- `reg_data`：输出所选寄存器值，供数码管显示。

---

## 支持的指令

当前对齐原内容实现，支持以下 RV32I 指令：

### R 型

- `add`
- `sub`
- `xor`
- `or`
- `and`
- `sll`
- `srl`
- `sra`
- `slt`
- `sltu`

### I 型 ALU

- `addi`
- `xori`
- `ori`
- `andi`
- `slli`
- `srli`
- `srai`
- `slti`
- `sltiu`

### 访存

- `lw`
- `sw`

### 分支 / 跳转

- `beq`
- `bne`
- `blt`
- `bge`
- `bltu`
- `bgeu`
- `jal`
- `jalr`

### U 型

- `lui`

---

## 顶层与 IO 映射

板级顶层位于 [RVSCCPU_Top.v](/D:/plcpu_sim/sccpu-fpga/sccpu_fpga/source/FPGATop/RVSCCPU_Top.v)。

整体连接关系：

- `clk_div` 产生 CPU 时钟 `Clk_CPU`
- `imem` 提供指令输入
- `dm` 提供数据存储
- `MIO_BUS` 对 RAM 和简单外设地址进行译码
- `Multi_CH32` 选择显示数据源
- `seg7x16` 驱动开发板数码管

当前 `MIO_BUS` 的地址映射：

- `0xffff0004`：读取拨码开关 `sw_i`
- `0xffff000c`：写数码管显示寄存器
- 其余地址：访问数据 RAM

---

## 指令存储说明

指令 ROM 位于 [imem.v](/D:/plcpu_sim/sccpu-fpga/sccpu_fpga/source/imem.v)。

当前实现特点：

- 深度为 `256 x 32-bit`，已与根目录参考实现对齐。
- 默认镜像文件为 `Test_30_Instr.dat`。
- 为避免 ModelSim 工作目录变化导致加载失败，`imem.v` 会按多种相对路径尝试读取镜像文件。

如果你要替换程序镜像，优先替换：

`sccpu-fpga/sccpu_fpga/source/Test_30_Instr.dat`

---

## 仿真

推荐工作目录：

`\plcpu_sim\sccpu-fpga\sccpu_fpga\source`

命令行编译示例：

```powershell
vlog ctrl_encode_def.v PC.v NPC.v EXT.v ctrl.v alu.v RF.v imem.v SCCPU.v FPGATop\dm.v FPGATop\MIO_BUS.v tb_rvsccpu.v
```

带 FPGA 顶层的补充编译：

```powershell
vlog FPGATop\clk_div.v FPGATop\Multi_CH32.v FPGATop\seg7x16.v FPGATop\RVSCCPU_Top.v
```

本仓库内已实际验证上述两条 `vlog` 命令可以通过编译。

如果需要运行 testbench，可使用：

```powershell
vsim -c work.tb_rvsccpu
```

如果运行阶段失败，优先检查：

- ModelSim license 是否可用
- 当前工作目录是否在 `source/`
- 指令镜像文件是否存在

---

## 与根目录版本的关系

这份 FPGA 子项目当前遵循以下原则：

- CPU 控制逻辑、ALU/NPC/EXT 行为尽量与根目录版本一致。
- FPGA 子项目只保留板级必须的差异。
- 不再单独维护一套与根目录语义明显分叉的 CPU 核心。

如果后续修改根目录 CPU，建议同步检查本目录中的这些文件：

- `SCCPU.v`
- `ctrl.v`
- `ctrl_encode_def.v`
- `alu.v`
- `EXT.v`
- `NPC.v`
- `PC.v`
- `RF.v`

---

## 当前已知限制

- `tb_rvsccpu.v` 目前更偏基础联调，不是严格的自动判分式回归测试。
- 数据存储器 `dm.v` 仍是简单字寻址 RAM，没有扩展字节/半字访存。
- 板级外设目前只有开关输入和数码管输出，IO 映射比较精简。

---

## 建议维护方式

- 以原内容 CPU RTL 为主版本。
- FPGA 目录只维护板级适配、存储映射和显示逻辑。
- 每次调整 CPU 核心后，至少重新执行一次 `vlog` 编译检查。
