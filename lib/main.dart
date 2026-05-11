import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'dart:async';
import 'package:flutter/services.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NFC主题切换',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _nfcStatus = '等待NFC扫描...';
  bool _isNfcAvailable = false;
  bool _isNfcEnabled = false;
  ThemeModel _currentTheme = ThemeModel(
    name: '默认主题',
    primaryColor: Colors.blue,
    backgroundColor: Color(0xFFE3F2FD),
    wallpaperIndex: 0,
  );

  // 内置的主题配置
  List<ThemeModel> themes = [
    ThemeModel(
      name: '海洋主题',
      primaryColor: Colors.blue,
      backgroundColor: Color(0xFFE3F2FD),
      wallpaperIndex: 0,
    ),
    ThemeModel(
      name: '森林主题',
      primaryColor: Colors.green,
      backgroundColor: Color(0xFFE8F5E8),
      wallpaperIndex: 1,
    ),
    ThemeModel(
      name: '沙漠主题',
      primaryColor: Colors.orange,
      backgroundColor: Color(0xFFFFF3E0),
      wallpaperIndex: 2,
    ),
    ThemeModel(
      name: '夜空主题',
      primaryColor: Colors.purple,
      backgroundColor: Color(0xFFEDE7F6),
      wallpaperIndex: 3,
    ),
    ThemeModel(
      name: '樱花主题',
      primaryColor: Colors.pink,
      backgroundColor: Color(0xFFFCE4EC),
      wallpaperIndex: 4,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkNfcAvailability();
    _startNfcSession();
  }

  void _checkNfcAvailability() async {
    try {
      bool isAvailable = await NfcManager.instance.isAvailable();
      setState(() {
        _isNfcAvailable = isAvailable;
        if (isAvailable) {
          _nfcStatus = 'NFC可用，等待扫描...';
        } else {
          _nfcStatus = '设备不支持NFC或NFC不可用';
        }
      });

      if (isAvailable) {
        _checkNfcEnabled();
      }
    } catch (e) {
      setState(() {
        _nfcStatus = '检查NFC可用性失败: $e';
      });
    }
  }

  void _checkNfcEnabled() async {
    try {
      bool isEnabled = await NfcManager.instance.isEnabled ?? false;
      setState(() {
        _isNfcEnabled = isEnabled;
        if (!isEnabled) {
          _nfcStatus = '请启用NFC功能';
        }
      });
    } catch (e) {
      print('检查NFC启用状态失败: $e');
    }
  }

  void _startNfcSession() {
    if (!_isNfcAvailable || !_isNfcEnabled) return;

    try {
      NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          setState(() {
            _nfcStatus = '正在读取标签信息...';
          });

          try {
            // 尝试读取NDEF记录或其他NFC数据
            Ndef? ndef = Ndef.from(tag);
            if (ndef != null) {
              NdefMessage? message = await ndef.read();
              if (message != null && message.records.isNotEmpty) {
                String content = utf8.decode(message.records.first.payload);

                // 根据读取到的内容匹配主题
                ThemeModel? matchedTheme = _findThemeByNfcContent(content);

                if (matchedTheme != null) {
                  setState(() {
                    _currentTheme = matchedTheme;
                    _nfcStatus = '主题已切换为: ${matchedTheme.name}';
                  });
                } else {
                  setState(() {
                    _nfcStatus = '未找到匹配的主题: $content';
                  });
                }
              } else {
                // 如果没有NDEF记录，尝试其他方式读取
                _handleNonNdefTag(tag);
              }
            } else {
              // 如果不是NDEF标签，尝试其他方式
              _handleNonNdefTag(tag);
            }
          } catch (e) {
            setState(() {
              _nfcStatus = '读取失败: ${e.toString()}';
            });
          }

          // 延迟后恢复等待状态
          Timer(Duration(seconds: 2), () {
            if (mounted) {
              setState(() {
                _nfcStatus = '等待NFC扫描...';
              });
            }
          });
        },
        onError: (error) {
          setState(() {
            _nfcStatus = 'NFC错误: ${error.toString()}';
          });
        },
      );
    } catch (e) {
      setState(() {
        _nfcStatus = '启动NFC会话失败: ${e.toString()}';
      });
    }
  }

  void _handleNonNdefTag(NfcTag tag) {
    // 对于非NDEF标签，我们可以根据标签类型或其他特征来决定主题
    // 这里我们使用标签的ID的一部分作为主题选择依据
    String? tagId = tag.data?['id'];
    if (tagId != null) {
      int hash = tagId.hashCode.abs();
      int themeIndex = hash % themes.length;
      ThemeModel selectedTheme = themes[themeIndex];

      setState(() {
        _currentTheme = selectedTheme;
        _nfcStatus = '主题已切换为: ${selectedTheme.name}';
      });
    } else {
      setState(() {
        _nfcStatus = '无法识别的标签';
      });
    }
  }

  ThemeModel? _findThemeByNfcContent(String content) {
    // 根据NFC内容查找对应的主题
    switch (content.toLowerCase()) {
      case 'ocean':
      case 'theme_1':
        return themes[0]; // 海洋主题
      case 'forest':
      case 'theme_2':
        return themes[1]; // 森林主题
      case 'desert':
      case 'theme_3':
        return themes[2]; // 沙漠主题
      case 'night':
      case 'theme_4':
        return themes[3]; // 夜空主题
      case 'cherry':
      case 'theme_5':
        return themes[4]; // 樱花主题
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('NFC主题切换'),
        backgroundColor: _currentTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          color: _currentTheme.backgroundColor,
        ),
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isNfcAvailable ? Icons.nfc : Icons.nfc_off,
                        size: 100,
                        color: _isNfcAvailable ? _currentTheme.primaryColor : Colors.red,
                      ),
                      SizedBox(height: 20),
                      Text(
                        _nfcStatus,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _isNfcAvailable ? _currentTheme.primaryColor : Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (!_isNfcAvailable || !_isNfcEnabled)
                        Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: ElevatedButton(
                            onPressed: () {
                              // 在实际应用中，这里应该打开系统设置
                              _openNfcSettings();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _currentTheme.primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            child: Text('启用NFC'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Container(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '当前主题: ${_currentTheme.name}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _currentTheme.primaryColor,
                      ),
                    ),
                    SizedBox(height: 10),
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.grey[300],
                        image: DecorationImage(
                          image: AssetImage('assets/wallpaper${_currentTheme.wallpaperIndex + 1}.jpg'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      '说明:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '1. 将手机靠近NFC标签以切换主题\n'
                          '2. 不同的NFC标签会触发不同的主题\n'
                          '3. 主题包括颜色方案和壁纸',
                      style: TextStyle(fontSize: 14),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'NFC状态: ${_isNfcAvailable ? '可用' : '不可用'} | '
                          '${_isNfcEnabled ? '已启用' : '已禁用'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openNfcSettings() {
    // 这里应该打开系统的NFC设置页面
    // 由于Flutter无法直接打开NFC设置，我们提示用户手动打开
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('启用NFC'),
          content: Text('请前往系统设置中启用NFC功能'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('确定'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    try {
      NfcManager.instance.stopSession();
    } catch (e) {
      print('停止NFC会话时出错: $e');
    }
    super.dispose();
  }
}

// 主题模型类
class ThemeModel {
  final String name;
  final Color primaryColor;
  final Color backgroundColor;
  final int wallpaperIndex;

  ThemeModel({
    required this.name,
    required this.primaryColor,
    required this.backgroundColor,
    required this.wallpaperIndex,
  });
}