import Foundation
import Observation

@MainActor
@Observable
final class CatalogLoader {
    enum State {
        case loading
        case loaded(Catalog)
        case failed(String)
    }

    private(set) var state: State = .loading

    func load() async {
        state = .loading
        let result: Result<Catalog, Error> = await Task.detached(priority: .userInitiated) {
            do {
                guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json") else {
                    throw CocoaError(.fileNoSuchFile)
                }
                return .success(try Catalog.decode(from: Data(contentsOf: url)))
            } catch { return .failure(error) }
        }.value
        switch result {
        case .success(let catalog): state = .loaded(catalog)
        case .failure: state = .failed("The place catalog could not be loaded.")
        }
    }
}
