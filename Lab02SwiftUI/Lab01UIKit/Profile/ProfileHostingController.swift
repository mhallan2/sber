import SwiftUI

typealias ProfileHostingController = UIHostingController<ProfileView>

extension UIHostingController where Content == ProfileView {
    convenience init(store: ProfileStore, onLogout: @escaping () -> Void, onReset: @escaping () -> Void) {
        self.init(rootView: ProfileView(store: store, onLogout: onLogout, onReset: onReset))
    }
}
