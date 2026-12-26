import Foundation
@testable import RoampassCore

// Test support, not a test. Foundation re-exports the Objective-C runtime, which declares `typedef struct objc_category *Category`.
// In any file that imports both Foundation and RoampassCore, a bare `Category` in a TYPE position (`Set<Category>`, `[Category: Int]`,
// `_ c: Category`) is "ambiguous for type lookup". A declaration of the module being compiled wins over imports, so this alias
// makes `Category` mean `RoampassCore.Category` in the whole test module.
typealias Category = RoampassCore.Category
