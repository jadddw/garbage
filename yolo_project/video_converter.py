"""
视频转码工具
使用ffmpeg将视频转换为浏览器兼容的H.264编码
"""

import subprocess
import os
import glob


def find_ffmpeg():
    """查找ffmpeg路径"""
    # 可能的ffmpeg路径
    possible_paths = [
        r"C:\Program Files\ffmpeg\bin\ffmpeg.exe",
        r"C:\Program Files (x86)\ffmpeg\bin\ffmpeg.exe",
        r"C:\ffmpeg\bin\ffmpeg.exe",
        "ffmpeg"  # 系统PATH中
    ]

    # 尝试使用glob查找
    try:
        pattern = r"C:\Program Files\ffmpeg*\bin\ffmpeg.exe"
        found = glob.glob(pattern)
        if found:
            possible_paths.insert(0, found[0])
    except:
        pass

    for path in possible_paths:
        try:
            subprocess.run([path, '-version'], capture_output=True, check=True, timeout=5)
            return path
        except:
            continue

    return None


def convert_to_h264(input_path, output_path):
    """
    使用ffmpeg将视频转换为H.264编码的MP4

    Args:
        input_path: 输入视频路径
        output_path: 输出视频路径

    Returns:
        bool: 转换是否成功
    """
    ffmpeg_path = find_ffmpeg()

    if not ffmpeg_path:
        print("⚠️ 未找到ffmpeg，跳过转码")
        return False

    try:
        # 转换命令
        cmd = [
            ffmpeg_path,
            '-i', input_path,
            '-c:v', 'libx264',  # H.264编码
            '-preset', 'fast',   # 快速编码
            '-crf', '23',        # 质量设置（0-51，23是默认）
            '-c:a', 'aac',       # 音频编码
            '-b:a', '128k',      # 音频码率
            '-movflags', '+faststart',  # 优化网页播放
            '-y',                # 覆盖输出文件
            output_path
        ]

        print(f"🔄 使用ffmpeg转换为H.264编码: {ffmpeg_path}")
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)

        if result.returncode == 0 and os.path.exists(output_path):
            print("✅ 视频转码成功！")
            return True
        else:
            print(f"❌ ffmpeg转码失败: {result.stderr[:200]}")
            return False

    except subprocess.TimeoutExpired:
        print("❌ ffmpeg转码超时")
        return False
    except Exception as e:
        print(f"❌ 转码出错: {str(e)}")
        return False


def is_ffmpeg_available():
    """检查ffmpeg是否可用"""
    return find_ffmpeg() is not None
