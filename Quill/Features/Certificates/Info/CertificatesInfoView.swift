import SwiftUI
import NimbleViews
import Zsign

struct CertificatesInfoView: View {
	@Environment(\.dismiss) var dismiss
	@State var data: Certificate?
	@State private var _appleID: AppleIDMarker?

	var cert: CertificatePair

	var body: some View {
		NBNavigationView(cert.nickname ?? "", displayMode: .inline) {
			Form {
				Section {} header: {
					Image("Cert")
						.resizable()
						.scaledToFit()
						.frame(width: 107, height: 107)
						.frame(maxWidth: .infinity, alignment: .center)
				}

				if let appleID = _appleID {
					NBSection(.localized("Apple ID")) {
						_info(.localized("Name"), description: appleID.displayName)
						_info(.localized("Apple ID"), description: appleID.appleID)
						_info(.localized("Team Name"), description: appleID.teamName)
						_info(.localized("Team ID"), description: appleID.teamID)
					}
					Section {
						if let expiration = cert.expiration {
							_info("Last profile expiry", description: expiration.expirationInfo().formatted)
						}
						_info(.localized("Signed Apps Last"), description: String.localized("7 days"))
						_info(.localized("Revoked"), description: cert.revoked ? "✓" : "✗")
					} footer: {
						Text(.localized("Each app gets its own provisioning profile from Apple when you sign it. Re-sign apps before 7 days pass to keep them opening."))
					}
				}

				if let data {
					_infoSection(data: data)
					_entitlementsSection(data: data)
					_miscSection(data: data)
				}

				VoidCertificateExportSection(cert: cert)

				Section {
					Button(.localized("Open in Files"), systemImage: "folder") {
						if let url = Storage.shared.getUuidDirectory(for: cert)?.toSharedDocumentsURL() { UIApplication.open(url) }
					}
				}
			}
			.toolbar {
				NBToolbarButton(role: .close)
			}
		}
		.onAppear {
			data = Storage.shared.getProvisionFileDecoded(for: cert)
			_appleID = AppleIDAccount.marker(for: cert)
		}
	}
}

extension CertificatesInfoView {
	@ViewBuilder
	private func _infoSection(data: Certificate) -> some View {
		NBSection(.localized("Info")) {
			_info(.localized("Name"), description: data.Name)
			_info(.localized("AppID Name"), description: data.AppIDName)
			_info(.localized("Team Name"), description: data.TeamName)
		}

		Section {
			_info(.localized("Expires"), description: data.ExpirationDate.expirationInfo().formatted)
				.foregroundStyle(data.ExpirationDate.expirationInfo().color)

			_info(.localized("Revoked"), description: cert.revoked ? "✓" : "✗")

			if let ppq = data.PPQCheck {
				_info(.localized("PPQCheck"), description: ppq ? "✓" : "✗")
			}
		}
	}

	@ViewBuilder
	private func _entitlementsSection(data: Certificate) -> some View {
		if let entitlements = data.Entitlements {
			Section {
				NavigationLink(.localized("View Entitlements")) {
					CertificatesInfoEntitlementView(entitlements: entitlements)
				}
			}
		}
	}

	@ViewBuilder
	private func _miscSection(data: Certificate) -> some View {
		NBSection(.localized("Misc")) {
			_disclosure(.localized("Platform"), keys: data.Platform)

			if let all = data.ProvisionsAllDevices {
				_info(.localized("Provision All Devices"), description: all.description)
			}

			if let devices = data.ProvisionedDevices {
				_disclosure(.localized("Provisioned Devices"), keys: devices)
			}

			_disclosure(.localized("Team Identifiers"), keys: data.TeamIdentifier)

			if let prefix = data.ApplicationIdentifierPrefix{
				_disclosure(.localized("Identifier Prefix"), keys: prefix)
			}
		}
	}

	@ViewBuilder
	private func _info(_ title: String, description: String) -> some View {
		LabeledContent(title) {
			Text(description)
		}
		.copyableText(description)
	}

	@ViewBuilder
	private func _disclosure(_ title: String, keys: [String]) -> some View {
		DisclosureGroup(title) {
			ForEach(keys, id: \.self) { key in
				Text(key)
					.foregroundStyle(Color(uiColor: .secondaryLabel))
					.copyableText(key)
			}
		}
	}
}

 
/// Export only by a deliberate on-device action. Never send signing material to a web endpoint.
struct VoidCertificateExportSection: View {
	@ObservedObject var cert: CertificatePair
	@State private var showPassword = false
	@State private var bundleID = ""
	@State private var working = false
	@State private var generatedProfile: URL?
	@State private var generatedIdentifier: String?
	@State private var errorMessage: String?

	var body: some View {
		Section {
			if let url = Storage.shared.getFile(.certificate, from: cert) {
				ShareLink(item: url) {
					Label("Export certificate (.p12)", systemImage: "square.and.arrow.up")
				}
				if let password = cert.password, !password.isEmpty {
					DisclosureGroup("Certificate password", isExpanded: $showPassword) {
						Text(password)
							.font(.system(.footnote, design: .monospaced))
							.textSelection(.enabled)
							.privacySensitive()
					}
				}
			}
			if let profile = Storage.shared.getFile(.provision, from: cert) {
				ShareLink(item: profile) {
					Label("Export existing provisioning profile", systemImage: "doc.badge.arrow.up")
				}
			}
		} header: {
			Text("Private signing files")
		} footer: {
			Text("The P12 contains your private key. Save it in a private location and never post it or its password online. LiveContainer must be signed by the same identity before importing its P12.")
		}

		if AppleIDAccount.isAppleID(cert) {
			Section {
				TextField("App bundle identifier", text: $bundleID)
					.textInputAutocapitalization(.never)
					.autocorrectionDisabled()
				Button {
					generateProfile()
				} label: {
					HStack {
						Label("Request Apple development profile", systemImage: "doc.badge.plus")
						if working { Spacer(); ProgressView() }
					}
				}
				.disabled(working || cert.revoked || !validBundleID)
				if let identifier = generatedIdentifier {
					LabeledContent("Issued for", value: identifier)
						.font(.footnote)
						.textSelection(.enabled)
				}
				if let profile = generatedProfile {
					ShareLink(item: profile) {
						Label("Export issued .mobileprovision", systemImage: "square.and.arrow.up")
					}
				}
				if let errorMessage {
					Text(errorMessage).font(.footnote).foregroundStyle(.secondary)
				}
			} header: {
				Text("Developer provisioning")
			} footer: {
				Text("Apple issues an app-specific profile for registered devices. Creating a new identifier can use one of your account's App IDs. Free profiles normally expire after seven days; a profile is not a universal signing certificate.")
			}
		}
	}

	private var validBundleID: Bool {
		bundleID.count <= 200 && bundleID.range(of: "^[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+$", options: .regularExpression) != nil
	}

	@MainActor
	private func generateProfile() {
		guard validBundleID, !working else { return }
		let identifier = bundleID
		working = true
		errorMessage = nil
		generatedIdentifier = nil
		if let old = generatedProfile { try? FileManager.default.removeItem(at: old.deletingLastPathComponent()) }
		generatedProfile = nil
		Task { @MainActor in
			defer { working = false }
			do {
				let issued = try await AppleIDAccount.provision(cert, bundleIdentifier: identifier)
				let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
				try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
				let file = folder.appendingPathComponent("development.mobileprovision")
				try issued.profile.write(to: file, options: [.atomic, .completeFileProtection])
				generatedIdentifier = issued.bundleIdentifier
				generatedProfile = file
			} catch {
				errorMessage = error.localizedDescription
			}
		}
	}
}
