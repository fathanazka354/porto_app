import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/themes/app_theme.dart';
import '../../../core/utils/network_helper.dart';

class WebViewScreen extends StatefulWidget {
  final String initialUrl;
  
  const WebViewScreen({
    super.key,
    required this.initialUrl,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen>
    with TickerProviderStateMixin {
  WebViewController? _controller;
  late AnimationController _loadingController;
  late Animation<double> _loadingAnimation;
  
  bool _isLoading = true;
  bool _hasError = false;
  bool _isControllerReady = false;
  bool _hasTriedFallback = false;
  String _currentUrl = '';
  String _pageTitle = '';
  double _loadingProgress = 0.0;
  
  // Timeout handling
  Timer? _loadingTimeout;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _checkInternetAndInitialize();
  }

  Future<void> _checkInternetAndInitialize() async {
    // Tambahkan delay untuk memastikan widget sudah fully mounted
    await Future.delayed(const Duration(milliseconds: 300));
    
    try {
      final connectivity = await NetworkHelper.checkConnectivity();
      
      if (connectivity['canProceed']) {
        _initializeWebView();
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        print('Network connectivity issue: ${connectivity['message']}');
      }
    } catch (e) {
      print('Error in connectivity check: $e');
      // Fallback: coba initialize WebView anyway
      _initializeWebView();
    }
  }

  void _initializeAnimations() {
    _loadingController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _loadingAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _loadingController,
      curve: Curves.easeInOut,
    ));
    _loadingController.repeat();
  }

  void _initializeWebView() {
    try {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setUserAgent(AppConstants.userAgent)
        ..enableZoom(true)
        ..setBackgroundColor(const Color(0x00000000))
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (int progress) {
              if (mounted) {
                setState(() {
                  _loadingProgress = progress / 100.0;
                });
              }
            },
            onPageStarted: (String url) {
              print('Page started loading: $url');
              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _hasError = false;
                  _currentUrl = url;
                });
                HapticFeedback.lightImpact();
                
                // Set timeout untuk loading
                _loadingTimeout?.cancel();
                _loadingTimeout = Timer(const Duration(seconds: 30), () {
                  if (mounted && _isLoading) {
                    print('Loading timeout for URL: $url');
                    setState(() {
                      _isLoading = false;
                      _hasError = true;
                    });
                    _loadingController.stop();
                  }
                });
              }
            },
            onPageFinished: (String url) {
              print('Page finished loading: $url');
              _loadingTimeout?.cancel(); // Cancel timeout karena loading selesai
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
                _loadingController.stop();
                HapticFeedback.mediumImpact();
                _getPageTitle();
              }
            },
            onWebResourceError: (WebResourceError error) {
              print('WebView Error: ${error.description}');
              print('Error Code: ${error.errorCode}');
              print('Error Type: ${error.errorType}');
              print('Failed URL: ${error.url}');
              print('Is main frame: ${error.isForMainFrame}');
              
              // Hanya handle error untuk main frame, bukan sub-resources
              if (error.isForMainFrame != false) {
                // Coba fallback URL jika URL utama gagal dan belum pernah coba fallback
                if (!_hasTriedFallback && error.url == widget.initialUrl) {
                  print('Trying fallback URL: ${AppConstants.fallbackUrl}');
                  _hasTriedFallback = true;
                  // Delay sedikit sebelum load fallback
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (mounted && _controller != null) {
                      _controller!.loadRequest(Uri.parse(AppConstants.fallbackUrl));
                    }
                  });
                  return;
                }
                
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasError = true;
                  });
                  _loadingController.stop();
                  HapticFeedback.heavyImpact();
                }
              }
            },
            onNavigationRequest: (NavigationRequest request) {
              print('Navigation request: ${request.url}');
              return NavigationDecision.navigate;
            },
          ),
        );
        
      if (mounted) {
        setState(() {
          _isControllerReady = true;
        });
        
        // Load URL setelah controller siap dengan delay kecil
        _loadUrlWithRetry(widget.initialUrl);
      }
    } catch (e) {
      print('Error initializing WebView: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  Future<void> _loadUrlWithRetry(String url, {int retryCount = 0}) async {
    const maxRetries = 2;
    const retryDelay = Duration(milliseconds: 500);
    
    try {
      // Delay progresif berdasarkan retry count
      await Future.delayed(Duration(milliseconds: 200 + (retryCount * 300)));
      
      if (mounted && _controller != null) {
        print('Loading URL (attempt ${retryCount + 1}): $url');
        await _controller!.loadRequest(Uri.parse(url));
      }
    } catch (e) {
      print('Error loading URL (attempt ${retryCount + 1}): $e');
      
      if (retryCount < maxRetries && mounted) {
        print('Retrying in ${retryDelay.inMilliseconds}ms...');
        await Future.delayed(retryDelay);
        _loadUrlWithRetry(url, retryCount: retryCount + 1);
      } else {
        print('Max retries reached, showing error');
        if (mounted) {
          setState(() {
            _isLoading = false;
            _hasError = true;
          });
          _loadingController.stop();
        }
      }
    }
  }

  Future<void> _getPageTitle() async {
    try {
      if (_controller != null) {
        final title = await _controller!.getTitle();
        if (title != null && mounted) {
          setState(() {
            _pageTitle = title;
          });
        }
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _refresh() async {
    if (_controller == null) return;
    
    HapticFeedback.mediumImpact();
    setState(() {
      _isLoading = true;
      _hasError = false;
      _hasTriedFallback = false; // Reset fallback flag untuk retry
    });
    _loadingController.repeat();
    
    try {
      await _controller!.reload();
    } catch (e) {
      print('Error refreshing: $e');
      // Jika reload gagal, coba load ulang URL
      try {
        await _controller!.loadRequest(Uri.parse(widget.initialUrl));
      } catch (e2) {
        print('Error loading URL after refresh failed: $e2');
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        _loadingController.stop();
      }
    }
  }

  void _goBack() async {
    if (_controller != null && await _controller!.canGoBack()) {
      HapticFeedback.lightImpact();
      await _controller!.goBack();
    }
  }

  void _goForward() async {
    if (_controller != null && await _controller!.canGoForward()) {
      HapticFeedback.lightImpact();
      await _controller!.goForward();
    }
  }

  void _showOptionsMenu() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildOptionsMenu(),
    );
  }

  @override
  void dispose() {
    _loadingTimeout?.cancel();
    _loadingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // WebView
          if (!_hasError && _isControllerReady && _controller != null)
            WebViewWidget(controller: _controller!),
          
          // Error State
          if (_hasError)
            _buildErrorState(),
          
          // Loading Overlay
          if (_isLoading || !_isControllerReady)
            _buildLoadingOverlay(),
          
          // Loading Progress Bar
          if (_isLoading && _loadingProgress > 0)
            _buildProgressBar(),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _pageTitle.isNotEmpty ? _pageTitle : AppConstants.appName,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (_currentUrl.isNotEmpty)
            Text(
              _currentUrl,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.textSecondaryColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
        ),
        IconButton(
          onPressed: _showOptionsMenu,
          icon: const Icon(Icons.more_vert),
          tooltip: 'Options',
        ),
      ],
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.primaryGradient,
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: AppTheme.backgroundColor.withOpacity(0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _loadingAnimation,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _loadingAnimation.value * 2 * 3.14159,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.primaryGradient,
                    ),
                    child: const Icon(
                      Icons.web,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Loading...',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_loadingProgress * 100).toInt()}%',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 3,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
        ),
        child: LinearProgressIndicator(
          value: _loadingProgress,
          backgroundColor: Colors.transparent,
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      color: AppTheme.backgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.errorColor.withOpacity(0.1),
                ),
                child: Icon(
                  Icons.wifi_off,
                  size: 40,
                  color: AppTheme.errorColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Gagal Memuat Halaman',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Website tidak dapat dimuat. Pastikan:\n• Koneksi internet aktif\n• URL website benar\n• Website tidak sedang down',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppTheme.textSecondaryColor,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'URL: ${widget.initialUrl}',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppTheme.textSecondaryColor.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (_controller != null) {
                        _hasTriedFallback = true;
                        setState(() {
                          _isLoading = true;
                          _hasError = false;
                        });
                        _loadingController.repeat();
                        _controller!.loadRequest(Uri.parse(AppConstants.fallbackUrl));
                      }
                    },
                    icon: const Icon(Icons.home),
                    label: const Text('Google'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            onPressed: _goBack,
            icon: const Icon(Icons.arrow_back_ios),
            tooltip: 'Back',
          ),
          IconButton(
            onPressed: _goForward,
            icon: const Icon(Icons.arrow_forward_ios),
            tooltip: 'Forward',
          ),
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: () {
              if (_controller != null) {
                _controller!.loadRequest(Uri.parse(widget.initialUrl));
              }
            },
            icon: const Icon(Icons.home),
            tooltip: 'Home',
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsMenu() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.textSecondaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Opsi Browser',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 20),
          _buildOptionItem(
            icon: Icons.home,
            title:             'Halaman Utama',
            onTap: () {
              Navigator.pop(context);
              if (_controller != null) {
                _controller!.loadRequest(Uri.parse(widget.initialUrl));
              }
            },
          ),
          _buildOptionItem(
            icon: Icons.refresh,
            title: 'Muat Ulang',
            onTap: () {
              Navigator.pop(context);
              _refresh();
            },
          ),
          _buildOptionItem(
            icon: Icons.share,
            title: 'Bagikan',
            onTap: () {
              Navigator.pop(context);
              // Implement share functionality
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: AppTheme.primaryColor,
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          color: AppTheme.textPrimaryColor,
        ),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
