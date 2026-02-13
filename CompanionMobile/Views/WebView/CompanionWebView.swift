import SwiftUI
import WebKit

struct CompanionCredentials {
  var username: String
  var password: String
}

struct CompanionWebView: UIViewRepresentable {
  let url: URL
  let credentials: CompanionCredentials

  func makeUIView(context: Context) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.allowsInlineMediaPlayback = true

    let webView = WKWebView(frame: .zero, configuration: configuration)
    webView.navigationDelegate = context.coordinator
    webView.allowsBackForwardNavigationGestures = true
    webView.scrollView.keyboardDismissMode = .onDrag
    webView.load(URLRequest(url: url, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 30))
    return webView
  }

  func updateUIView(_ webView: WKWebView, context: Context) {
    context.coordinator.credentials = credentials
    if webView.url != url {
      webView.load(URLRequest(url: url, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 30))
    }
  }

  func makeCoordinator() -> Coordinator {
    Coordinator(credentials: credentials)
  }

  final class Coordinator: NSObject, WKNavigationDelegate {
    var credentials: CompanionCredentials

    init(credentials: CompanionCredentials) {
      self.credentials = credentials
    }

    func webView(
      _ webView: WKWebView,
      didReceive challenge: URLAuthenticationChallenge,
      completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
      guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodHTTPBasic else {
        completionHandler(.performDefaultHandling, nil)
        return
      }

      let username = credentials.username.trimmingCharacters(in: .whitespacesAndNewlines)
      let password = credentials.password.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !username.isEmpty, !password.isEmpty else {
        completionHandler(.performDefaultHandling, nil)
        return
      }

      let credential = URLCredential(user: username, password: password, persistence: .forSession)
      completionHandler(.useCredential, credential)
    }
  }
}
