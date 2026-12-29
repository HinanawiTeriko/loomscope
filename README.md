# Loomscope

[![CI](https://github.com/HinanawiTeriko/loomscope/actions/workflows/ci.yml/badge.svg)](https://github.com/HinanawiTeriko/loomscope/actions/workflows/ci.yml)

[在线体验八套示例](https://hinanawiteriko.github.io/loomscope/) · [Mooncakes 软件包](https://mooncakes.io/docs/HinanawiTeriko/loomscope)

Loomscope 把本地项目画成一张可拖动的文件关系图。导入一个文件夹，选择项目类型，就能沿着连线查看依赖、查找符号，并跳到声明所在的源码行。

![Loomscope 展示 TypeScript 项目的依赖关系与 App.tsx 的导出符号](docs/loomscope.png)

## 作为 MoonBit 库使用

在 MoonBit 项目中执行 `moon add HinanawiTeriko/loomscope@0.1.0`，在调用方的 `moon.pkg` 中加入以下配置。

```moonbit
import {
  "HinanawiTeriko/loomscope",
}
pkgtype(kind: "executable")
```

将以下代码保存为 `main.mbt`，在该包目录执行 `moon run . --target js`。预期输出为 `main.py -> helper.py`。

```moonbit
///|
fn main {
  let files = { "main.py": "import helper", "helper.py": "def greet(): pass" }
  guard @loomscope.analyze_files("python", files) is Some(graph) else {
    abort("invalid project")
  }
  for edge in graph.edges {
    println(
      "\{graph.nodes[edge.source].path} -> \{graph.nodes[edge.target].path}",
    )
  }
}
```

`analyze_files` 接受项目类型和相对路径到源码的映射。可选类型为 `web`、`java`、`python`、`moonbit`、`go`、`rust`、`cpp`、`godot`。它会统一 Windows 路径分隔符，忽略不匹配的文件。未知类型或归一化后的路径冲突返回 `None`。边的起点和终点均为节点数组的下标。

`recommend(paths[:])` 按下文的工程标记和文件数量推荐类型。分析完成后调用 `let net = graph.network()` 创建可复用的邻接索引。用 `net.shortest_path(from_id, to_id)` 查找包含起点和终点的最短依赖路径，无法到达时返回空数组。用 `net.visible(root, false, ["test"])` 查找从起点可达的非测试节点，将第二个参数设为 `true` 可反向查询。隐藏的节点仍参与路径计算。

在调用方的 `moon.pkg` 中额外导入 `"HinanawiTeriko/loomscope/examples"`，即可通过 `@examples.projects()["web"].files` 获取网页同款示例。每次调用都会创建独立的文件映射，适合修改源码后重复分析。

## 本机启动

从 [GitHub 仓库](https://github.com/HinanawiTeriko/loomscope) 获取完整应用。进入仓库根目录后，可执行 `moon run cmd/demo --target native` 运行上述示例，也可按下面的步骤启动网页版。

需要 MoonBit 工具链、Python 3 和支持文件夹选择的现代浏览器。请使用 `moonc 1.0.0-rc3` 或更高版本，可通过 `moon version --all` 核对。构建和浏览无需安装 npm 依赖。

```sh
./scripts/build.sh
python3 -m http.server 4173 --bind 127.0.0.1 --directory dist
```

打开 [Loomscope](http://127.0.0.1:4173/)。也可以在安装了 npm 的环境中直接运行 `npm start`。服务仅提供 `dist/` 下的静态文件。页面使用 ES 模块和 Web Worker，需要经 HTTP 打开。

## 浏览项目

1. 打开左上角项目菜单，先试用八套内置示例。它们和本地文件走相同的分析流程。
2. 点击「导入文件夹」选择项目根目录。工具先根据根目录的工程文件推荐类型，未命中时选择匹配文件最多的类型。右上角可以切换类型，同一文件夹无需重复选择。
3. 每个圆点代表一个文件，颜色对应左下角的图例，圆点大小随邻接文件数变化。箭头从引用方向目标文件延伸，例如子类指向基类、入口指向主场景。相同起点、终点和关系类型只计一次。
4. 点击节点查看详情。点击依赖或被引用文件继续导航，点击符号定位到源码行。源码预览只读，长文件只显示开头或目标行附近的 2,000 行。
5. 使用 `Ctrl K` 或 `⌘ K` 搜索文件、相对路径和符号。筛选按钮可隐藏指定类别，搜索命中隐藏节点后会恢复该类别。
6. 在右栏选择目标文件查看最短依赖路径。例如在默认示例中，从 `App.tsx` 选择 `src/lib/date.ts`，可沿 `Sidebar.tsx` 和 `NoteList.tsx` 逐步跳转。筛选菜单的「仅看依赖」和「仅看引用方」以点击时选中的文件为起点，包含间接关系。点击「全部显示」取消筛选。

拖动画布可平移，滚轮围绕光标缩放。拖动节点后它会固定在放下的位置，中心出现白点。双击节点或在右栏解除固定。右上角可暂停布局、重新布局或适配画布。重新布局会清除手动固定。

## 项目类型

| 类型 | 图中的关系 | 右栏重点 |
| --- | --- | --- |
| TypeScript / JavaScript | 静态导入、再导出、字面量动态导入、CommonJS 引用、样式引用 | 导出符号、文件依赖、外部与未解析依赖 |
| Java | 显式导入、静态导入、通配符导入、同包与全限定名引用、继承和接口实现 | 包名、类、接口、枚举、记录、构造器、方法及外部导入 |
| Python | 本地模块、包入口、相对导入、常见的 `src/` 布局 | 类、函数、导入模块、第三方与未解析模块 |
| MoonBit | 模块包含包、包包含文件、包之间的导入，支持两种清单格式 | 包路径、函数、类型、测试和外部包 |
| Go | `go.mod`、包导入、同包跨文件引用 | 包名、函数、接收者方法、类型和外部包 |
| Rust | `mod` 文件声明、`use` 路径、分组导入和再导出 | 模块路径、函数、结构体、枚举和 trait |
| C / C++ | 引号和尖括号形式的 `#include`、头文件间的引用 | 命名空间、类型、函数、宏及未解析头文件 |
| Godot | `res://` 路径和场景、资源 UID、主场景、场景实例、挂载脚本、资源、GDScript 和 C# 的直接继承 | 场景节点、信号连接、类型、方法和基类 |

当文件夹中存在多套工程时，默认推荐顺序如下。每种类型还需要有对应的可索引文件。工具只读取本地文本，不会调用编译器、构建工具或包管理器。

| 类型 | 根目录识别标记 |
| --- | --- |
| Godot | `project.godot` |
| MoonBit | `moon.mod`、`moon.mod.json` |
| Go | `go.mod` |
| Rust | `Cargo.toml` |
| Java | `pom.xml`、`build.gradle`、`build.gradle.kts` |
| C / C++ | `CMakeLists.txt`、`meson.build` |
| Python | `pyproject.toml`、`setup.py` |
| TypeScript / JavaScript | `package.json` |

### 示例与解析范围

- **Go**　打开 `greeter`，从 `main.go` 进入 `message/hello.go`，再沿同包引用找到 `format.go` 里的常量。包导入连到目标目录中全部非测试 Go 文件，每个目录使用最近的 `go.mod`。同包引用按标识符匹配，可能受局部同名变量影响。暂不计算构建标签、平台条件和 `replace` 指令。
- **Rust**　打开 `compass`，从 `main.rs` 进入 `geo/mod.rs`，再查看 `point.rs` 的 `distance` 方法。支持 `foo.rs` 和 `foo/mod.rs`，可解析常见的 `crate`、`self`、`super` 路径。模块声明和导入分别计数。宏展开、内联模块作用域、`#[path]` 以及工作区跨 crate 引用可能无法解析。
- **C / C++**　打开 `vectors`，从 `main.cpp` 沿头文件关系找到 `vector.hpp` 和 `point.h`。引号包含先查当前目录，两种写法都会尝试就近的 `include/` 和项目根目录。自定义编译参数、宏展开和条件编译不参与解析，函数识别主要覆盖常见声明和定义。

Java 示例中，打开 `MemoryCatalog.java` 可沿「实现」关系进入 `Catalog.java`，点击方法查看声明行。分析器按源码声明的包名定位类型，无需 JDK，也不会执行 Maven 或 Gradle。每对文件优先显示继承或实现关系。重复的全限定名及有歧义的通配符引用会跳过，嵌套类型、生成源码和运行时依赖可能无法解析。

Godot 示例中可从 `Sky.tscn` 沿实例关系进入 `Star.tscn`，再查看挂载的 `Star.gd` 和基类 `Light.gd`。场景内部的对象列在右栏，图中以文件为单位。UID 来自同一项目的 `.tscn` 和 `.tres` 文件头，可用于主场景、外部资源和脚本加载。UID 缺失或重复时优先使用保存的资源路径。

## 数据和范围

- 源码以 UTF-8 在浏览器中读取，分析器不会执行、修改或上传项目文件。刷新后需重新导入。保存或增删文件后，请再次导入目录获取新快照。
- 排除 `.git`、`.godot`、`.mooncakes`、`node_modules`、`_build`、`dist`、虚拟环境等目录。每种类型按相对路径排序后最多读取 600 个文件，每个文件不超过 512 KiB，合计不超过 12 MiB。超限、含空字节或无法读取的匹配文件计入底部的跳过数。
- 分析器基于静态词法规则。它支持常见导入写法和 `@/` 到 `src/` 的映射。自定义解析器、运行时拼接路径、复杂宏和跨命名空间的同名 C# 类型可能缺失或误连。外部依赖和未解析引用只列在详情中。

## 开发与测试

`graph.mbt` 和 `lexer.mbt` 提供通用模型与词法处理。八个分析器分别位于 `go.mbt`、`rust.mbt`、`cpp.mbt`、`java.mbt`、`web.mbt`、`python.mbt`、`moonbit.mbt`、`godot.mbt`。`api.mbt` 输出图和详情标题，`force.mbt` 计算布局与固定位置，`search.mbt` 对匹配结果排序。`web/` 负责浏览器文件接口、Worker、Canvas 绘制和交互。

```sh
# MoonBit 测试
moon test --target js

# 完整回归，需 Node.js 22+ 和本机 Chromium
npm ci
CHROMIUM_EXECUTABLE=/usr/bin/chromium npm test
```

浏览器测试启动临时回环服务，使用临时混合项目检查类型切换、空结果、源码定位、搜索、拖动固定和窄屏布局。可以把 `CHROMIUM_EXECUTABLE` 换成本机浏览器路径。

## 许可证

Loomscope 采用 [MIT 许可证](LICENSE)。
