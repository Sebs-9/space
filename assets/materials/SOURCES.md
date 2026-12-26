# 材质来源

| 工程路径 | 原始材质 | 许可证 |
| --- | --- | --- |
| armor/ | [Metal Plates 001](https://ambientcg.com/view?id=MetalPlates001) | CC0 1.0 |
| rock/ | [Rock 030](https://ambientcg.com/view?id=Rock030) | CC0 1.0 |

两套均来自 ambientCG 的 1K JPG 下载包。工程收录了运行所需的贴图，使用 OpenGL 方向的法线贴图。材质资源定义了三平面映射比例、粗糙度、金属度与法线强度。

飞船主舰体由 `shaders/hull_cladding.gdshader` 生成错缝装甲、露出金属的边缘和表面粗糙度。其余喷涂部件使用 `hull_paint.tres` 的噪声贴图，并复用 Metal Plates 001 的法线贴图。裸露框架和引擎外壳使用独立的金属度和粗糙度设置。

[ambientCG 许可说明](https://docs.ambientcg.com/license/)
