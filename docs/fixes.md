# 交付代码修改记录

原厂交付（D:\tmp\bake 组件层）直接编译无法通过，以下修改都已应用到
`D:\tmp\bake` 和 `Z:\hcrtos`（合并后）。若原厂发新版本组件层，需重新套用。

## 1. 链接顺序：ui.lib 与 app 互依赖

**现象**：链接 mainLocal 失败，6 个 `flow_of_event_handler_cb_idd_main_*` 符号 undefined。

**原因**：`app`（手写 actions_*.cpp）引用 ui.lib 里 EEZ 生成的 flow 回调，
ui.lib 里的 flow 又调用 app 的 action 函数——静态库按需提取成员，
原厂链接顺序 `ui app` 导致处理 ui.lib 时成员全被跳过。

**修复**：`lv_port_pc_vscode/source/CMakeLists.txt` 三个 target 的链接行改为
组内迭代解析（app 在前、ui 在后，包进 start/end-group）：

```cmake
target_link_libraries(mainUsb PRIVATE SDL2 usb-1.0 "-Wl,--start-group" app utils samgr_pc_usb ui "-Wl,--end-group" stdc++ usb-1.0)
target_link_libraries(mainSocket PRIVATE SDL2 usb-1.0 "-Wl,--start-group" app utils samgr_pc_socket ui "-Wl,--end-group" stdc++ usb-1.0)
target_link_libraries(mainLocal PRIVATE SDL2 usb-1.0 "-Wl,--start-group" app utils console samgr ui "-Wl,--end-group" stdc++ usb-1.0)
```

注意 `samgr` 若需要 whole-archive 语义，保持原厂的
`"-Wl,--whole-archive" samgr "-Wl,--no-whole-archive"` 写法。

## 2. hsvc_bake_api.cpp 非 void 函数缺 return（SIGILL 崩溃）

**现象**：模拟器启动 0.7 秒即崩，gdb 定位 SIGILL（ud2 指令）。

**原因**：`hsvc/api/hsvc_bake_api.cpp` 两个非 void 函数函数体没有 return，
gcc 对该未定义行为生成 ud2。items 为空时循环跳过、落到函数末尾就触发。

**修复**（文件 `components/hsvc/source/hsvc/api/hsvc_bake_api.cpp`）：

```cpp
int BakeApi::BakeCanUpdateStartLogoByNetwork()
{
    //return SimpleRequest(...);
    return 0;   /* FIX(2026-11-28): 非 void 函数缺 return，gcc 生成 ud2 */
}

int BakeApi::BakeGetStartLogoMsgByDisk(...)
{
    ...
    for (auto& item : items) {
        std::cout << item.name << std::endl;
    }
    return 0;   /* FIX(2026-11-28): 非 void 函数缺 return */
}
```

## 3. actions_main.cpp 空 vector 取 [0]（SIGSEGV 崩溃）

**现象**：修完 #2 后启动又崩，SIGSEGV。

**原因**：`app/actions_main.cpp` 第 253 行附近，`BakeGetMenusByN(vec, 1)` 之后
直接 `vec[0]`——PC 上没有 sqlite 服务，菜单列表为空。板子上有数据库不受影响。

**修复**：

```cpp
g_bake->BakeGetMenusByN(vec, 1);
if (vec.empty()) {          /* FIX(2026-11-28): PC 无 sqlite，列表为空 */
    std::cout << "menu list empty" << std::endl;
    return;
}
std::cout << "菜谱名称 : " << vec[0].menuName << ...
```

## 4. applications/Kconfig 补 bakebox 注册（合并到基线时）

原厂交付的 Kconfig 是老版本且漏了 bakebox 的应用名默认值。在基线
`components/applications/Kconfig` 中补两行：

```
default "hstudio-bakebox" if BR2_PACKAGE_APPS_HSTUDIO_BAKEBOX   # defaults 区末尾
source "apps-hstudio-bakebox/Kconfig"                            # source 列表末尾
```

## 5. 构建系统兼容性备注

- `samgr` 子工程 `cmake_minimum_required` 低于 3.5，新版 CMake 需加
  `-DCMAKE_POLICY_VERSION_MINIMUM=3.5`
- 工具链路径靠环境变量 `HSTUDIO_PATH`（预设里用 `$env{HSTUDIO_PATH}/mingw32`）
- 运行时需要 4 个 DLL 与 exe 同目录：SDL2.dll、libstdc++-6.dll、
  libgcc_s_dw2-1.dll、libwinpthread-1.dll（均在 D:\HStudioEnvironment\mingw32\bin）

## 6. 交付 ZIP 中文文件名编码（bsdtar 无 UTF-8 标记）

**现象**：用 Windows 自带 `tar.exe -a -cf`（bsdtar）打的游戏交付包，中文目录名
在 Windows 资源管理器里显示正常，但 Python `zipfile` / Linux `unzip` 解压乱码
（`00-客户上手包` → `00-┐═╗º╔╧╩╓░ⁿ`）。

**原因**：bsdtar 把中文写成 GBK 字节，却没有置位 ZIP general purpose bit 11
（UTF-8 filename flag）。Windows 按本地 GBK 代码页解释正好正常，跨平台工具按
CP437 解码就乱。

**修复**：改用 Python `zipfile` 重打包，写入时自动置位 UTF-8 flag：

```python
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for dirpath, dirnames, filenames in os.walk(src):
        for d in dirnames:
            arc = 'hcrtos/' + os.path.relpath(os.path.join(dirpath,d), src).replace('\\','/') + '/'
            z.writestr(zipfile.ZipInfo(arc), b'')
        for f in filenames:
            arc = 'hcrtos/' + os.path.relpath(os.path.join(dirpath,f), src).replace('\\','/')
            z.write(os.path.join(dirpath,f), arc)
```

关键点：顶层 arc 前缀必须固定写 `hcrtos/`（不能用 `os.path.dirname(src)` 的实际
目录名 `meikong-sdk-customer`），这样解压到 `Z:\` 才与课程路径对齐。最终包
`D:\meikong-sdk-customer.zip`，745 MB / 16756 条目，UTF-8 flag=True。
**约定：以后打含中文路径的 ZIP 一律用 Python zipfile，不用 bsdtar。**
