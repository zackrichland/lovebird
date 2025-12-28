//
//  widgetsBundle.swift
//  widgets
//
//  Lovebird Widget Bundle - includes home screen widgets and Live Activity
//

import WidgetKit
import SwiftUI

@main
struct LovebirdWidgetBundle: WidgetBundle {
    var body: some Widget {
        // Home screen and lock screen widgets
        LovebirdWidget()
        
        // Live Activity for Dynamic Island and lock screen
        DoodleLiveActivity()
    }
}
