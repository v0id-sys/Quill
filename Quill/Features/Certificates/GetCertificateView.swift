import SwiftUI
import NimbleViews
import NukeUI

enum CertificateProviders {
	typealias Provider = RemoteConfigData.Provider

	static let builtIn: [Provider] = [
		Provider(name: "Apple Developer Program", detail: "Your own certificate straight from Apple. $99 a year.", url: URL(string: "https://developer.apple.com/programs/enroll/")!, icon: "apple.logo", official: true),
		Provider(name: "Signulous", detail: "Certificates registered to your device, with their own signing app.", url: URL(string: "https://www.signulous.com")!, icon: "signature", official: false, iconURL: URL(string: "https://www.signulous.com/apple-touch-icon.png")),
		Provider(name: "UDID Registrations", detail: "Registers your device on a developer account and sends you the certificate files.", url: URL(string: "https://www.udidregistrations.com")!, icon: "iphone.badge.checkmark", official: false, iconURL: URL(string: "https://www.udidregistrations.com/apple-touch-icon.png")),
		Provider(name: "KravaSign", detail: "Device certificates you can import straight into Quill.", url: URL(string: "https://www.kravasign.com")!, icon: "checkmark.seal.fill", official: false, iconURL: URL(string: "https://www.kravasign.com/images/logo.png"))
	]

	@MainActor
	static var current: [Provider] {
		if let remote = RemoteConfig.shared.data.certificateProviders, !remote.isEmpty { return remote }
		return builtIn
	}
}

struct GetCertificateView: View {
	@Environment(\.dismiss) private var dismiss
	@ObservedObject private var _remote = RemoteConfig.shared
	@State private var _isImportPresenting = false
	@ScaledMetric private var _providerTile: CGFloat = 36
	@ScaledMetric private var _providerSymbol: CGFloat = 17
	@State private var _certificateCountBeforeImport = 0

	private var _providers: [CertificateProviders.Provider] { CertificateProviders.current }

	var body: some View {
		NBNavigationView(.localized("Get a Certificate"), displayMode: .inline) {
			Form {
				Section {
					VStack(alignment: .leading, spacing: 8) {
						Text("v0id.sign").font(.system(.largeTitle, design: .monospaced).bold())
						Text("Developer identity").font(.title3.weight(.semibold))
						Text("Create a free Apple development certificate on this device, or import one that you already own.")
							.font(.subheadline).foregroundStyle(.secondary)
					}
					.frame(maxWidth: .infinity, alignment: .leading)
					.padding(.vertical, 8)
				}
				.listRowBackground(Color.clear)

				Section {
					Button {
						_certificateCountBeforeImport = Storage.shared.getAllCertificates().count
						_isImportPresenting = true
					} label: {
						Label("Set up free signing or import certificate", systemImage: "checkmark.seal")
					}
				} footer: {
					Text("No v0id subscription or payment. Apple limits free accounts to three installed apps per device, ten App IDs, and seven-day profiles. Signing files can only be issued by Apple or imported from an identity you own.")
				}
			}
			.toolbar {
				NBToolbarButton(role: .close)
			}
			.sheet(isPresented: $_isImportPresenting, onDismiss: {
				if Storage.shared.getAllCertificates().count > _certificateCountBeforeImport {
					dismiss()
				}
			}) {
				CertificatesAddView()
					.presentationDetents([.medium, .large])
			}
		}
	}
}

extension GetCertificateView {
	@ViewBuilder
	private func _icon(for provider: CertificateProviders.Provider) -> some View {
		let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
		let symbol = Image(systemName: provider.icon ?? "link")
			.font(.system(size: _providerSymbol, weight: .semibold))
			.foregroundStyle(.white)
			.frame(width: _providerTile, height: _providerTile)
			.background(shape.fill(provider.official == true ? AnyShapeStyle(Color.black) : AnyShapeStyle(TintShapeStyle())))

		if let iconURL = provider.iconURL {
			LazyImage(url: iconURL) { state in
				if let image = state.image {
					image
						.resizable()
						.scaledToFill()
						.frame(width: _providerTile, height: _providerTile)
						.clipShape(shape)
						.overlay(shape.strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
				} else {
					symbol
				}
			}
			.frame(width: 36, height: 36)
		} else {
			symbol
		}
	}

	@ViewBuilder
	private func _row(_ provider: CertificateProviders.Provider) -> some View {
		Button {
			UIApplication.open(provider.url)
		} label: {
			HStack(spacing: 14) {
				_icon(for: provider)
				VStack(alignment: .leading, spacing: 2) {
					Text(provider.name)
						.foregroundStyle(.primary)
					Text(provider.detail)
						.font(.footnote)
						.foregroundStyle(Color(uiColor: .secondaryLabel))
						.fixedSize(horizontal: false, vertical: true)
				}
				Spacer(minLength: 8)
				Image(systemName: "arrow.up.right")
					.font(.footnote.weight(.semibold))
					.foregroundStyle(Color(uiColor: .secondaryLabel))
			}
			.padding(.vertical, 2)
		}
	}
}
