import Foundation

class BasePlatformViewManager<BaseComponent: BasePlatformViewComponent> {
    weak var currentBaseComponent: BaseComponent?
    private var componentsByViewId: [Int64: WeakComponentBox<BaseComponent>] = [:]

    func register(baseComponent: BaseComponent) {
        pruneReleasedComponents()
        componentsByViewId[baseComponent.viewId] = WeakComponentBox(baseComponent)
        currentBaseComponent = baseComponent
    }

    func unregister(viewId: Int64) {
        pruneReleasedComponents()
        componentsByViewId[viewId] = nil
        if currentBaseComponent?.viewId == viewId {
            currentBaseComponent = nil
        }
    }

    func updateViewHeight(viewId: Int64) {
        pruneReleasedComponents()
        componentsByViewId[viewId]?.value?.notifyHeightChanged(force: true)
    }

    func submitComponent(viewId: Int64) {
        pruneReleasedComponents()
        componentsByViewId[viewId]?.value?.submit()
    }

    func onDispose(viewId: Int64) {
        let component = componentsByViewId[viewId]?.value
        unregister(viewId: viewId)
        component?.onDispose()
    }

    private func pruneReleasedComponents() {
        componentsByViewId = componentsByViewId.filter { $0.value.value != nil }
    }
}

private final class WeakComponentBox<T: AnyObject> {
    weak var value: T?

    init(_ value: T) {
        self.value = value
    }
}
