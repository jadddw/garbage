"""
视频YOLO检测模块
支持 mp4, avi, mov 等常见视频格式
"""

import os
import cv2
from yolo_detector import get_yolo_model


def detect_video(video_path, save_path, conf_threshold=0.25, progress_callback=None):
    """
    对视频进行YOLO检测

    Args:
        video_path: 输入视频路径
        save_path: 结果视频保存路径
        conf_threshold: 置信度阈值
        progress_callback: 进度回调函数 callback(current_frame, total_frames, detections)

    Returns:
        dict: 包含统计信息的字典
        {
            'total_frames': 总帧数,
            'fps': 视频帧率,
            'duration': 视频时长（秒）,
            'detections_summary': 检测统计
        }
    """
    # 获取 YOLO 模型
    model = get_yolo_model()

    # 打开视频
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        raise Exception(f"无法打开视频文件: {video_path}")

    # 获取视频信息
    fps = int(cap.get(cv2.CAP_PROP_FPS))
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    duration = total_frames / fps if fps > 0 else 0

    print(f"视频信息: {width}x{height}, {fps}fps, {total_frames}帧, {duration:.2f}秒")

    # 创建视频写入器
    fourcc = cv2.VideoWriter_fourcc(*'mp4v')  # 使用 mp4v 编码
    out = cv2.VideoWriter(save_path, fourcc, fps, (width, height))

    if not out.isOpened():
        cap.release()
        raise Exception(f"无法创建输出视频文件: {save_path}")

    # 统计信息
    detections_summary = {}
    current_frame = 0

    print("开始处理视频...")

    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break

            current_frame += 1

            # YOLO 推理
            results = model.predict(
                source=frame,
                conf=conf_threshold,
                save=False,
                verbose=False  # 减少输出
            )

            # 提取检测信息并绘制
            frame_detections = []
            if len(results) > 0:
                result = results[0]

                # 统计检测到的类别
                for box in result.boxes:
                    class_name = result.names[int(box.cls[0])]
                    confidence = float(box.conf[0])

                    frame_detections.append({
                        'class': class_name,
                        'confidence': confidence
                    })

                    # 更新总体统计
                    if class_name not in detections_summary:
                        detections_summary[class_name] = 0
                    detections_summary[class_name] += 1

                # 获取标注后的帧
                annotated_frame = result.plot()
            else:
                annotated_frame = frame

            # 写入输出视频
            out.write(annotated_frame)

            # 进度回调
            if progress_callback:
                progress_callback(current_frame, total_frames, frame_detections)

            # 打印进度
            if current_frame % 30 == 0:  # 每30帧打印一次
                progress = (current_frame / total_frames) * 100
                print(f"进度: {current_frame}/{total_frames} ({progress:.1f}%)")

        print(f"视频处理完成！共处理 {current_frame} 帧")

    finally:
        # 释放资源
        cap.release()
        out.release()

    # 返回统计信息
    return {
        'total_frames': total_frames,
        'processed_frames': current_frame,
        'fps': fps,
        'duration': duration,
        'width': width,
        'height': height,
        'detections_summary': detections_summary
    }


def get_video_info(video_path):
    """
    获取视频基本信息（不进行检测）

    Args:
        video_path: 视频路径

    Returns:
        dict: 视频信息
    """
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        raise Exception(f"无法打开视频文件: {video_path}")

    info = {
        'fps': int(cap.get(cv2.CAP_PROP_FPS)),
        'total_frames': int(cap.get(cv2.CAP_PROP_FRAME_COUNT)),
        'width': int(cap.get(cv2.CAP_PROP_FRAME_WIDTH)),
        'height': int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT)),
    }

    info['duration'] = info['total_frames'] / info['fps'] if info['fps'] > 0 else 0

    cap.release()

    return info
