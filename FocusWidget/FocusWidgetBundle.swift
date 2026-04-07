//
//  FocusWidgetBundle.swift
//  FocusWidget
//
//  Created by PETER KIMOTHO on 25/03/2026.
//

import WidgetKit
import SwiftUI

@main
struct FocusWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusWidget()
        FocusWidgetControl()
        FocusWidgetLiveActivity()
    }
}
