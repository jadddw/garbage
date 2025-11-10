# 图片上传与YOLO检测系统

一个完整的图片上传和物体检测Web应用，使用Flask后端、YOLOv8模型和HTML/CSS/JavaScript前端。

## ✨ 功能特性

### 图片上传
- ✅ 支持拖拽上传图片
- ✅ 点击选择图片上传
- ✅ 实时预览上传的图片
- ✅ 显示文件信息（文件名、大小、类型）
- ✅ 支持多种图片格式（PNG, JPG, JPEG, GIF, BMP）
- ✅ 文件大小限制（最大16MB）

### YOLO物体检测
- ✅ 自动进行YOLOv8物体检测
- ✅ 显示标注后的图片（带检测框和标签）
- ✅ 显示检测结果详情（物体类别、置信度、位置）
- ✅ 支持80种常见物体检测（COCO数据集）

### 历史记录
- ✅ 自动保存所有检测历史
- ✅ 查看历史检测记录
- ✅ 点击历史记录快速查看结果
- ✅ 保留最近100条记录

## 📁 文件保存位置

### 项目目录结构
```
C:\Users\ddw27\Desktop\
├── app.py                   # Flask后端主程序
├── yolo_inference.py        # YOLO推理模块（基于apictureee.py）
├── apictureee.py           # 原始YOLO推理脚本（保留供参考）
├── requirements.txt         # Python依赖
├── yolov8n.pt              # YOLO模型文件
├── history.json            # 历史记录数据（自动创建）
├── templates/
│   └── index.html          # 前端页面
├── uploads/                # 上传的原始图片（自动创建）
│   └── [uuid]_filename.png
└── results/                # YOLO检测结果图片（自动创建）
    └── [uuid].jpg
```

### 文件说明

#### 1. **上传的图片** (`uploads/` 目录)
- **位置**: `C:\Users\ddw27\Desktop\uploads\`
- **命名格式**: `[UUID]_[原始文件名]`
- **示例**: `16dfdfe3-f408-47f2-8025-0b2c6dabdc8b_test.png`
- **说明**: 保存用户上传的原始图片，使用UUID避免文件名冲突

#### 2. **检测结果图片** (`results/` 目录)
- **位置**: `C:\Users\ddw27\Desktop\results\`
- **命名格式**: `[UUID].jpg`
- **示例**: `a7b3c5d9-1234-5678-9abc-def012345678.jpg`
- **说明**: 保存YOLO标注后的图片（带检测框和标签）

#### 3. **历史记录** (`history.json`)
- **位置**: `C:\Users\ddw27\Desktop\history.json`
- **格式**: JSON数组
- **内容**: 包含每次检测的详细信息
  - 时间戳
  - 原始文件名和路径
  - 结果图片路径
  - 检测到的物体列表（类别、置信度、坐标）
- **限制**: 自动保留最近100条记录

## 安装步骤

### 环境要求
- Python 3.8+
- Windows操作系统

### 依赖安装

1. 安装Python依赖：
```bash
pip install -r requirements.txt
```

**注意**: 首次安装会下载YOLOv8依赖包，可能需要几分钟时间。

## 运行方法

1. 启动Flask服务器：
```bash
python app.py
```

启动时会看到：
```
正在加载YOLO模型: C:/Users/ddw27/Desktop/yolov8n.pt
YOLO模型加载完成！
 * Running on http://0.0.0.0:5000
```

2. 打开浏览器，访问：
```
http://localhost:5000
```

## 📖 使用说明

### 上传检测

1. 打开网页后，有两种方式上传图片：
   - **方式1**: 点击"选择图片"按钮
   - **方式2**: 直接拖拽图片到上传区域

2. 选择图片后，会显示预览和文件信息

3. 点击"上传图片"按钮开始检测

4. 等待几秒后，会显示：
   - 标注后的图片（带检测框和标签）
   - 检测到的所有物体列表
   - 每个物体的类别、置信度和位置坐标

### 历史记录

1. 点击页面顶部的"历史记录"标签

2. 查看所有历史检测记录（最新的在最前面）

3. 点击任意历史记录，会自动切换到"上传检测"页面并显示该次检测的详细结果

## 🔧 技术架构

### 后端
- **Flask**: Web框架
- **YOLOv8**: 物体检测模型（Ultralytics）
- **模块化设计**:
  - `app.py`: 主应用程序
  - `yolo_inference.py`: YOLO推理模块（基于apictureee.py重构）

### 前端
- **HTML5/CSS3**: 页面结构和样式
- **原生JavaScript**: 交互逻辑
- **响应式设计**: 自适应不同屏幕尺寸

### 数据存储
- **JSON文件**: 历史记录持久化
- **文件系统**: 图片存储

## ⚙️ 配置说明

### 修改YOLO模型路径

如果需要修改模型位置，编辑 `yolo_inference.py:131` 或 `app.py:31`:

```python
# yolo_inference.py 文件末尾
def get_detector(model_path="你的模型路径", conf_threshold=0.1):
    ...

# app.py 中
MODEL_PATH = "你的模型路径"
```

### 调整置信度阈值

编辑 `app.py:32`:
```python
detector = get_detector(MODEL_PATH, conf_threshold=0.25)  # 默认0.25
```

- 降低阈值（如0.1）：检测更多物体，但可能有误检
- 提高阈值（如0.5）：只显示高置信度的检测，更准确但可能漏检

### 历史记录数量限制

编辑 `app.py:60`:
```python
if len(history) > 100:  # 修改为你想要的数量
    history = history[:100]
```

## 🎯 YOLO检测能力

本系统使用YOLOv8n模型，基于COCO数据集训练，可以检测80种常见物体：

**人和动物**: person, cat, dog, horse, sheep, cow, elephant, bear, zebra, giraffe

**交通工具**: bicycle, car, motorcycle, airplane, bus, train, truck, boat

**家具物品**: chair, couch, bed, dining table, toilet, tv, laptop, mouse, keyboard, cell phone, microwave, oven, toaster, sink, refrigerator

**更多类别**: 具体请参考COCO数据集标签

## 🚨 注意事项

1. **模型文件**: 确保 `yolov8n.pt` 在正确路径
2. **首次运行**: 可能需要下载额外的依赖，请耐心等待
3. **图片大小**: 建议上传图片不超过16MB
4. **历史记录**: 自动保留100条，旧记录会被删除
5. **文件清理**: uploads和results文件夹会不断积累文件，建议定期手动清理

## 📝 开发历史

### 当前版本功能
- ✅ 图片上传和预览
- ✅ YOLOv8物体检测
- ✅ 检测结果可视化
- ✅ 历史记录功能
- ✅ 模块化YOLO推理（yolo_inference.py）

### 未来改进计划
- [ ] 添加置信度阈值调整滑块
- [ ] 支持批量图片上传
- [ ] 添加文件自动清理机制
- [ ] 添加更多检测统计信息
- [ ] 支持视频检测
- [ ] 导出检测报告

## 📞 技术支持

如有问题，请检查：
1. Python版本是否 >= 3.8
2. 所有依赖是否正确安装
3. 模型文件路径是否正确
4. 端口5000是否被占用
