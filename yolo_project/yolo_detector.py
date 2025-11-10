"""
Web应用的YOLO推理模块（适配层）
核心算法在 apictureee.py，这里只做Web应用需要的适配工作
修改算法请直接修改 apictureee.py
"""

import os
import cv2
import sys

# 先注入自定义模块（用于加载旧版模型）
try:
    from custom_modules import inject_custom_modules
    inject_custom_modules()
except ImportError:
    print("⚠️ 未找到 custom_modules.py")

# 导入 apictureee.py 中的 YOLO 模型加载逻辑
# 我们会直接使用 apictureee.py 里的模型
from ultralytics import YOLO
import torch

# 全局模型缓存字典（支持多个模型）
_model_cache = {}


def get_yolo_model(model_path=None):
    """
    获取YOLO模型实例（支持多模型缓存）

    ⚠️ 如果要修改模型加载方式，请修改这里或 apictureee.py

    Args:
        model_path: 模型权重路径（默认自动查找当前目录下的yolov8n.pt）

    Returns:
        YOLO模型实例
    """
    # 如果没有指定路径，自动查找当前目录下的 yolov8n.pt
    if model_path is None:
        model_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "yolov8n.pt")

    # 使用绝对路径作为缓存键
    model_path = os.path.abspath(model_path)

    # 检查缓存中是否已有该模型
    if model_path not in _model_cache:
        print(f"正在加载YOLO模型: {model_path}")

        # 先应用兼容补丁（对所有模型都应用，避免检测失败）
        import ultralytics.utils.patches as patches

        # 保存原始函数
        original_torch_load = torch.load
        original_patches_torch_load = patches.torch_load

        def patched_torch_load(*args, **kwargs):
            # 对于本地训练的模型，使用 weights_only=False 是安全的
            kwargs['weights_only'] = False
            return original_torch_load(*args, **kwargs)

        # 应用 patch
        torch.load = patched_torch_load
        patches.torch_load = patched_torch_load

        try:
            _model_cache[model_path] = YOLO(model_path)
            print("✅ YOLO模型加载完成！")
        except Exception as e:
            print(f"❌ 模型加载失败: {e}")
            raise
        finally:
            # 恢复原始函数
            torch.load = original_torch_load
            patches.torch_load = original_patches_torch_load

    else:
        print(f"使用缓存的模型: {model_path}")

    return _model_cache[model_path]


def detect_image(image_path, save_path, conf_threshold=0.25, model_path=None):
    """
    对单张图片进行YOLO检测（Web应用专用）

    核心推理逻辑和 apictureee.py 里的 model.predict() 完全一样
    ⚠️ 如果要修改推理参数（如 conf, iou 等），请修改这里的 model.predict() 调用

    Args:
        image_path: 输入图片路径
        save_path: 结果图片保存路径
        conf_threshold: 置信度阈值（对应 apictureee.py 里的 conf_threshold）
        model_path: 模型文件路径（可选）

    Returns:
        list: 检测结果列表，每项包含 class, confidence, bbox
    """
    # 加载指定的模型（支持动态切换）
    model = get_yolo_model(model_path)

    # 执行推理（和 apictureee.py 里的 model.predict() 逻辑一样）
    results = model.predict(
        source=image_path,
        conf=conf_threshold,  # 置信度阈值
        save=False  # 不自动保存，我们手动控制
        # ⚠️ 如果 apictureee.py 里添加了其他参数，在这里也添加
    )

    # 以下是Web应用需要的额外处理（不在 apictureee.py 里）
    detections = []

    if len(results) > 0:
        result = results[0]

        # 提取检测信息（Web显示用）
        boxes = result.boxes
        for box in boxes:
            detection = {
                'class': result.names[int(box.cls[0])],
                'confidence': float(box.conf[0]),
                'bbox': box.xyxy[0].tolist()
            }
            detections.append(detection)

        # 保存标注后的图片（Web显示用）
        annotated_img = result.plot()
        cv2.imwrite(save_path, annotated_img)

    return detections

