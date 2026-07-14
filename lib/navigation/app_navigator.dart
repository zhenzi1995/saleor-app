import 'package:flutter/material.dart';

/// 全局 Navigator，用于页面 context 销毁后仍能跳转登录页。
final appNavigatorKey = GlobalKey<NavigatorState>();
