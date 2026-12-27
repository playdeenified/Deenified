import Flutter
import UIKit
import XCTest
import StoreKit
import StoreKitTest
import RevenueCat

class RunnerTests: XCTestCase {
  func testExample() {}

  #if targetEnvironment(simulator)
  /// Only the private launcher targets this test, on one selected simulator.
  @available(iOS 17.0, *)
  @MainActor
  func testInteractiveStoreKit() async throws {
    let env = ProcessInfo.processInfo.environment
    try XCTSkipUnless(
      env["SIMULATOR_UDID"] != nil &&
        env["SIMULATOR_UDID"] == env["DEENIFIED_INTERACTIVE_SIM"],
      "Use the interactive StoreKit launcher."
    )
    let url = try XCTUnwrap(Bundle(for: RunnerTests.self)
      .url(forResource: "Deenified", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = false
    session.timeRate = .realTime
    let expected = ["df_11.99_1m": Decimal(string: "11.99")!,
                    "df_59.99_1y": Decimal(string: "59.99")!]
    let products = try await Product.products(for: Set(expected.keys))
    guard Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0.price) }) == expected else {
      XCTFail("StoreKit did not load both local subscription prices.")
      return
    }
    print("STOREKIT_CHECK: both local products verified, purchase dialogs enabled")

    func currentPlan() async -> String? {
      for await result in StoreKit.Transaction.currentEntitlements {
        guard case .verified(let transaction) = result,
              transaction.environment == .xcode,
              expected[transaction.productID] != nil,
              transaction.revocationDate == nil,
              !transaction.isUpgraded,
              let expiration = transaction.expirationDate, expiration > Date()
        else { continue }
        return transaction.productID
      }
      return nil
    }

    for _ in 0..<100 {
      if flutterController != nil { break }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
    let controller = try XCTUnwrap(flutterController)
    let channel = FlutterMethodChannel(
      name: "deenified/interactive_storekit",
      binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, reply in
      Task { @MainActor in
        switch call.method {
        case "prices":
          reply(Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0.displayPrice) }))
        case "current":
          reply(await currentPlan())
        case "purchase":
          guard let id = call.arguments as? String,
                let product = products.first(where: { $0.id == id }) else {
            reply(FlutterError(code: "product", message: "Unknown test product", details: nil))
            return
          }
          if let active = await currentPlan(), active == id {
            reply(active)
            return
          }
          do {
            switch try await product.purchase() {
            case .success(.verified(let transaction))
              where transaction.environment == .xcode && transaction.productID == id:
              await transaction.finish()
              reply(await currentPlan())
            case .userCancelled, .pending:
              reply(nil)
            default:
              reply(FlutterError(code: "validation", message: "Unverified test purchase", details: nil))
            }
          } catch {
            reply(FlutterError(code: "purchase", message: error.localizedDescription, details: nil))
          }
        default:
          reply(FlutterMethodNotImplemented)
        }
      }
    }
    print("STOREKIT_CHECK: interactive channel ready, current plan \(await currentPlan() ?? "none")")
    defer {
      channel.setMethodCallHandler(nil)
      withExtendedLifetime(session) {}
    }
    try await Task.sleep(nanoseconds: 3_600_000_000_000)
  }

  @MainActor
  private var flutterController: FlutterViewController? {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .compactMap { $0.rootViewController as? FlutterViewController }.first
  }
  #endif

  /// Opt-in setup for manually testing the signed-in app with local purchases.
  /// StoreKitTest is linked only into this test target, never the shipping app.
  @available(iOS 17.0, *)
  @MainActor
  func testPrepareLocalStoreKitPurchase() async throws {
    try XCTSkipUnless(
      ProcessInfo.processInfo.environment["DEENIFIED_STOREKIT_MANUAL_TEST"] == "1",
      "Run with the Runner StoreKit scheme to prepare local purchases."
    )
    let url = try XCTUnwrap(Bundle(for: RunnerTests.self)
      .url(forResource: "Deenified", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = true
    defer { session.disableDialogs = false }
    session.timeRate = .realTime

    let expected: Set<String> = ["df_11.99_1m", "df_59.99_1y"]
    let products = try await Product.products(for: expected)
    XCTAssertEqual(Set(products.map(\.id)), expected)
    print("STOREKIT_CHECK: both local products loaded")

    // Wait for Flutter's normal initialization to link the signed-in account.
    for _ in 0..<100 {
      if Purchases.isConfigured && !Purchases.shared.isAnonymous { break }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
    try XCTSkipUnless(Purchases.isConfigured && !Purchases.shared.isAnonymous,
                     "Sign into the app before preparing this manual test.")

    let transaction = try await session.buyProduct(identifier: "df_11.99_1m")
    XCTAssertEqual(transaction.environment, .xcode)
    print("STOREKIT_CHECK: verified local test purchase created")

    // External StoreKit transactions arrive on an asynchronous SDK listener.
    // The first sync can return before that listener finishes posting the receipt.
    var customerInfo = try await Purchases.shared.syncPurchases()
    for _ in 0..<20 {
      if customerInfo.entitlements["Deenified Pro"]?.isActive == true { break }
      try await Task.sleep(nanoseconds: 500_000_000)
      customerInfo = try await Purchases.shared.customerInfo(fetchPolicy: .fetchCurrent)
    }
    XCTAssertTrue(customerInfo.entitlements["Deenified Pro"]?.isActive == true,
                  "RevenueCat must accept the local purchase for this test customer.")
    print("STOREKIT_CHECK: Deenified Pro active = \(customerInfo.entitlements["Deenified Pro"]?.isActive == true)")
  }
}
