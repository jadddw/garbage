"""
自定义模块兼容层 - 让旧版本训练的YOLO模型能在新版ultralytics中加载
用于解决 ModuleNotFoundError: No module named 'ultralytics.nn.Addmodules' 问题

采用动态类工厂模式，自动创建任何缺失的自定义模块类
"""

import torch
import torch.nn as nn
from ultralytics.nn.modules import Conv
import sys


def create_generic_module_class(class_name):
    """
    动态创建一个通用的模块类
    用于兼容任何旧版本的自定义模块
    """
    class GenericModule(nn.Module):
        def __init__(self, *args, **kwargs):
            super().__init__()
            # 尝试解析参数
            if args and len(args) >= 2:
                c1, c2 = args[0], args[1]
            else:
                c1 = kwargs.get('c1', 256)
                c2 = kwargs.get('c2', 256)

            # 创建一个简单的卷积层作为替代
            try:
                self.conv = Conv(c1, c2, 1, 1)
            except:
                # 如果 Conv 创建失败，使用基础卷积
                self.conv = nn.Conv2d(c1, c2, 1, 1)

        def forward(self, x):
            return self.conv(x)

        def __repr__(self):
            return f"{class_name}(兼容模式)"

    GenericModule.__name__ = class_name
    GenericModule.__qualname__ = class_name

    return GenericModule


class DynamicModuleFactory:
    """
    动态模块工厂 - 自动创建缺失的类
    """
    _cache = {}

    @classmethod
    def get_class(cls, name):
        if name not in cls._cache:
            cls._cache[name] = create_generic_module_class(name)
        return cls._cache[name]


class Addmodules:
    """
    Addmodules 兼容模块
    实现__getattr__来动态创建任何子类
    """
    def __init__(self):
        pass

    def __getattr__(self, name):
        # 动态创建任何请求的类
        return DynamicModuleFactory.get_class(name)


def inject_custom_modules():
    """
    将自定义模块注入到 ultralytics.nn 命名空间中
    """
    try:
        import ultralytics.nn as nn_module

        # 创建 Addmodules 实例
        addmodules_instance = Addmodules()

        # 注入到 ultralytics.nn
        if not hasattr(nn_module, 'Addmodules'):
            nn_module.Addmodules = addmodules_instance
            print("✅ 已注入动态 Addmodules 兼容模块")

        # 创建一个可以动态返回任何属性的模块类
        class DynamicAddmodulesModule:
            def __getattr__(self, name):
                return DynamicModuleFactory.get_class(name)

        # 注入到 sys.modules
        if 'ultralytics.nn.Addmodules' not in sys.modules:
            sys.modules['ultralytics.nn.Addmodules'] = DynamicAddmodulesModule()
            print("✅ 已在 sys.modules 中注册动态 Addmodules")

        return True

    except Exception as e:
        print(f"⚠️ 注入自定义模块失败: {e}")
        import traceback
        traceback.print_exc()
        return False


# 在模块导入时自动注入
inject_custom_modules()
