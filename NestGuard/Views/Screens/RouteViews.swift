//
//  RouteViews.swift
//  NestGuard — Screens 5 & 6
//
//  Care Route planner (build zone order + run a live round) and Transit
//  Checklist (crates, loading, departure).
//

import SwiftUI

// MARK: - Screen 5: Care Route

struct RoutePlannerView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showBuilder = false
    @State private var editingID: UUID? = nil
    @State private var draft = CareRoute()
    @State private var runningRoute: CareRoute? = nil
    @State private var toastMsg: String?

    var body: some View {
        ScreenScaffold(title: "Care Route", subtitle: "Order your walk-through & time it",
                       icon: "point.topleft.down.curvedto.point.bottomright.up", color: Palette.meadowDeep) {
            HStack(spacing: 12) {
                PrimaryButton(title: "Build Route", systemImage: "plus", color: Palette.meadowDeep) { startNew() }
                PrimaryButton(title: "Start Round", systemImage: "play.fill",
                              color: Palette.meadow, fill: false) { startRound() }
            }

            if store.routes.isEmpty {
                Card { EmptyState(systemImage: "map", title: "No routes yet",
                                  message: "Build a route to set the order you check zones.") }
            } else {
                VStack(spacing: 12) {
                    ForEach(store.routes) { route in routeCard(route) }
                }
            }
        }
        .toast($toastMsg)
        .sheet(isPresented: $showBuilder) { builder }
        .sheet(item: $runningRoute) { route in
            RoundRunner(route: route) { completed in
                runningRoute = nil
                if completed {
                    store.addCareLog(CareLog(kind: .observation, detail: "Completed \(route.name)"))
                    toastMsg = store.confirmSave("Round complete")
                }
            }
        }
    }

    private func routeCard(_ route: CareRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(route.name).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                Spacer()
                TagChip(text: "~\(route.estimatedMinutes) min", color: Palette.meadowDeep, filled: true)
            }
            // Control points
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(route.zoneOrder.enumerated()), id: \.offset) { idx, zoneID in
                    HStack(spacing: 12) {
                        VStack(spacing: 0) {
                            ZStack {
                                Circle().fill(Palette.meadow).frame(width: 22, height: 22)
                                Text("\(idx + 1)").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                            }
                            if idx < route.zoneOrder.count - 1 {
                                Rectangle().fill(Palette.meadow.opacity(0.3)).frame(width: 2, height: 22)
                            }
                        }
                        Text(store.zoneName(zoneID)).font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Palette.label)
                        Spacer()
                    }
                }
            }
            if !route.note.isEmpty {
                Text(route.note).font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)
            }
            HStack(spacing: 10) {
                ChipButton(title: "Start", systemImage: "play.fill", color: Palette.meadow) { runningRoute = route }
                ChipButton(title: "Edit", systemImage: "pencil", color: Palette.slate) { startEdit(route) }
            }
        }
        .cardSurface(16)
        .contextMenu {
            Button {
                store.routes.removeAll { $0.id == route.id }
                toastMsg = store.confirmSave("Route deleted")
            } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func startNew() {
        // A route is an order of zones, so it cannot be built before there are any.
        guard !store.zones.isEmpty else {
            settings.tap(); toastMsg = "Add a zone first"; return
        }
        editingID = nil
        draft = CareRoute(name: "New Route", zoneOrder: store.sortedZones.map { $0.id }, minutesPerStop: 5)
        showBuilder = true
    }
    private func startEdit(_ route: CareRoute) { editingID = route.id; draft = route; showBuilder = true }
    private func startRound() {
        guard let route = store.routes.first else { toastMsg = "Build a route first"; settings.tap(); return }
        runningRoute = route
    }
    private func save() {
        if draft.name.isEmpty { draft.name = "Route" }
        let index = editingID.flatMap { id in store.routes.firstIndex { $0.id == id } }
        let saved = store.commit(index == nil ? "Route saved" : "Route updated") {
            if let i = index { store.routes[i] = draft } else { store.routes.append(draft) }
        }
        guard let msg = settings.confirm(saved) else { return }
        toastMsg = msg
        showBuilder = false
    }

    private var builder: some View {
        FormSheet(title: editingID == nil ? "Build Route" : "Edit Route",
                  canSave: !draft.zoneOrder.isEmpty,
                  onCancel: { showBuilder = false }, onSave: save) {
            NGField(title: "Route name", placeholder: "e.g. Morning Round", text: $draft.name, systemImage: "map.fill")
            Stepper("~\(draft.minutesPerStop) min per stop", value: $draft.minutesPerStop, in: 1...30)
                .font(.system(size: 15, weight: .medium, design: .rounded))

            SectionHeader(title: "Stops in order", subtitle: "Estimated \(draft.estimatedMinutes) min")
            if draft.zoneOrder.isEmpty {
                Text("Add zones below.").font(.system(size: 13, design: .rounded)).foregroundColor(Palette.tertiary)
            }
            ForEach(Array(draft.zoneOrder.enumerated()), id: \.offset) { idx, zoneID in
                HStack(spacing: 10) {
                    Text("\(idx + 1)").font(.system(size: 13, weight: .bold))
                        .frame(width: 22, height: 22).background(Palette.meadow.opacity(0.18))
                        .foregroundColor(Palette.meadowDeep).clipShape(Circle())
                    Text(store.zoneName(zoneID)).font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.label)
                    Spacer()
                    Button { move(idx, by: -1) } label: { Image(systemName: "chevron.up") }
                        .disabled(idx == 0)
                    Button { move(idx, by: 1) } label: { Image(systemName: "chevron.down") }
                        .disabled(idx == draft.zoneOrder.count - 1)
                    Button { draft.zoneOrder.remove(at: idx) } label: {
                        Image(systemName: "minus.circle.fill").foregroundColor(Palette.danger)
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(Palette.surfaceAlt).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            let remaining = store.sortedZones.filter { z in !draft.zoneOrder.contains(z.id) }
            if !remaining.isEmpty {
                SectionHeader(title: "Add a stop")
                FlexibleChips(items: remaining.map { ($0.id, $0.name) }) { id in
                    draft.zoneOrder.append(id)
                }
            }
        }
    }

    private func move(_ index: Int, by offset: Int) {
        let new = index + offset
        guard new >= 0 && new < draft.zoneOrder.count else { return }
        draft.zoneOrder.swapAt(index, new)
    }
}

/// Tappable wrap of chips for adding zones.
struct FlexibleChips: View {
    var items: [(UUID, String)]
    var onTap: (UUID) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.0) { item in
                Button { onTap(item.0) } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text(item.1).font(.system(size: 14, weight: .semibold, design: .rounded))
                        Spacer()
                    }
                    .foregroundColor(Palette.meadowDeep)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Palette.meadow.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }.buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - Live round runner

struct RoundRunner: View {
    var route: CareRoute
    var onFinish: (Bool) -> Void
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings

    @State private var step = 0
    @State private var elapsed = 0
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationView {
            VStack(spacing: 22) {
                ProgressRing(progress: route.zoneOrder.isEmpty ? 0 : Double(step) / Double(route.zoneOrder.count),
                             color: Palette.meadow, size: 130, label: "\(step)/\(route.zoneOrder.count)")
                    .padding(.top, 20)

                Text(timeString).font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.label)
                Text("Elapsed time").font(.system(size: 13, design: .rounded)).foregroundColor(Palette.secondary)

                if step < route.zoneOrder.count {
                    VStack(spacing: 6) {
                        Text("Next stop").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                        Text(store.zoneName(route.zoneOrder[step]))
                            .font(.system(size: 24, weight: .heavy, design: .rounded)).foregroundColor(Palette.meadowDeep)
                    }
                    .padding(20).frame(maxWidth: .infinity)
                    .background(Palette.meadow.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal, 20)

                    PrimaryButton(title: step == route.zoneOrder.count - 1 ? "Finish Round" : "Mark Stop Done",
                                  systemImage: "checkmark", color: Palette.meadow) {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { step += 1 }
                        settings.tap()
                    }.padding(.horizontal, 20)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 50)).foregroundColor(Palette.meadow)
                        Text("All stops checked!").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(Palette.label)
                    }
                    PrimaryButton(title: "Save & Close", systemImage: "checkmark", color: Palette.meadow) {
                        settings.success(); onFinish(true)
                    }.padding(.horizontal, 20)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Palette.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(route.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Stop") { onFinish(false) }
                }
            }
            .onReceive(timer) { _ in if step < route.zoneOrder.count { elapsed += 1 } }
        }
    }
    private var timeString: String {
        String(format: "%02d:%02d", elapsed / 60, elapsed % 60)
    }
}

// MARK: - Screen 6: Transit Checklist

struct TransportPrepView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedID: UUID? = nil
    @State private var toastMsg: String?

    private var selectedIndex: Int? {
        store.transportPlans.firstIndex { $0.id == (selectedID ?? store.transportPlans.first?.id) }
    }

    var body: some View {
        ScreenScaffold(title: "Transit Checklist", subtitle: "Crates, water & departure",
                       icon: "shippingbox.fill", color: Palette.clay) {
            if let index = selectedIndex {
                HStack(spacing: 12) {
                    PrimaryButton(title: "Add Crate", systemImage: "plus", color: Palette.clay) { addCrate(index) }
                    PrimaryButton(title: "Confirm Load", systemImage: "checkmark.seal.fill",
                                  color: Palette.meadowDeep, fill: false) { confirm(index) }
                }
            }

            // Plan selector
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.transportPlans) { plan in
                        Button {
                            settings.tap(); selectedID = plan.id
                        } label: {
                            Text(plan.title.isEmpty ? "Trip" : plan.title)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .padding(.horizontal, 14).padding(.vertical, 9)
                                .foregroundColor((selectedID ?? store.transportPlans.first?.id) == plan.id ? .white : Palette.secondary)
                                .background((selectedID ?? store.transportPlans.first?.id) == plan.id ? Palette.clay : Palette.surfaceAlt)
                                .clipShape(Capsule())
                        }.buttonStyle(PressableStyle())
                    }
                    Button { newPlan() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus"); Text("New trip")
                        }
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .foregroundColor(Palette.clay).background(Palette.clay.opacity(0.12)).clipShape(Capsule())
                    }.buttonStyle(PressableStyle())
                }
            }

            if let index = selectedIndex {
                planDetail(index)
            } else {
                Card { EmptyState(systemImage: "shippingbox", title: "No trips planned",
                                  message: "Create a trip to prep crates and loading.") }
            }
        }
        .toast($toastMsg)
        .onAppear { if selectedID == nil { selectedID = store.transportPlans.first?.id } }
    }

    @ViewBuilder private func planDetail(_ index: Int) -> some View {
        let plan = store.transportPlans[index]
        // Readiness
        HStack(spacing: 14) {
            StatTile(value: "\(plan.loadedCount)/\(plan.crates.count)", label: "Crates loaded",
                     systemImage: "checkmark.circle.fill", color: plan.loadedCount == plan.crates.count && !plan.crates.isEmpty ? Palette.meadow : Palette.clay)
            StatTile(value: "\(plan.totalBirds)", label: "Birds", systemImage: "bird.fill", color: Palette.straw)
        }

        Card {
            VStack(alignment: .leading, spacing: 14) {
                NGField(title: "Trip title", placeholder: "e.g. Market run",
                        text: Binding(get: { store.transportPlans[index].title },
                                      set: { store.transportPlans[index].title = $0 }),
                        systemImage: "tag.fill")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Departure").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.secondary)
                    DatePicker("", selection: Binding(get: { store.transportPlans[index].departure },
                                                      set: { store.transportPlans[index].departure = $0 }))
                        .labelsHidden().accentColor(Palette.clay)
                }
                NGField(title: "Stops", placeholder: "Farm → Market → Home",
                        text: Binding(get: { store.transportPlans[index].stops },
                                      set: { store.transportPlans[index].stops = $0 }),
                        systemImage: "signpost.right.fill")
                NGField(title: "Note", placeholder: "Extra water, paperwork…",
                        text: Binding(get: { store.transportPlans[index].note },
                                      set: { store.transportPlans[index].note = $0 }),
                        systemImage: "text.alignleft")
            }
        }

        SectionHeader(title: "Crates", subtitle: "Tap to load", systemImage: "shippingbox.fill")
        if plan.crates.isEmpty {
            Text("No crates yet — add one above.").font(.system(size: 13, design: .rounded)).foregroundColor(Palette.tertiary)
        } else {
            ForEach(Array(plan.crates.enumerated()), id: \.element.id) { ci, crate in
                crateRow(index, ci)
            }
        }

        if plan.confirmed {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.seal.fill").foregroundColor(Palette.meadow)
                Text("Load confirmed — ready to depart \(Fmt.relativeDay(plan.departure)).")
                    .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Palette.meadowDeep)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.meadow.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }

        Button {
            store.transportPlans.remove(at: index); selectedID = store.transportPlans.first?.id
            toastMsg = store.confirmSave("Trip deleted")
        } label: {
            Text("Delete trip").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(Palette.danger)
        }.padding(.top, 4)
    }

    private func crateRow(_ planIndex: Int, _ crateIndex: Int) -> some View {
        let crate = store.transportPlans[planIndex].crates[crateIndex]
        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    store.transportPlans[planIndex].crates[crateIndex].loaded.toggle(); settings.tap()
                } label: {
                    Image(systemName: crate.loaded ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24)).foregroundColor(crate.loaded ? Palette.meadow : Palette.tertiary)
                }.buttonStyle(PressableStyle(scale: 0.8))
                Text(crate.label).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Palette.label)
                Spacer()
                Button {
                    store.transportPlans[planIndex].crates.remove(at: crateIndex)
                } label: { Image(systemName: "trash").foregroundColor(Palette.danger) }
            }
            HStack(spacing: 16) {
                Stepper("Birds: \(crate.birdCount)",
                        value: Binding(get: { store.transportPlans[planIndex].crates[crateIndex].birdCount },
                                       set: { store.transportPlans[planIndex].crates[crateIndex].birdCount = $0 }),
                        in: 0...50)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
            }
            Toggle(isOn: Binding(get: { store.transportPlans[planIndex].crates[crateIndex].hasWater },
                                 set: { store.transportPlans[planIndex].crates[crateIndex].hasWater = $0 })) {
                Label("Water in crate", systemImage: "drop.fill")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
            }.toggleStyle(SwitchToggleStyle(tint: Palette.sky))
        }
        .cardSurface(14)
    }

    private func newPlan() {
        let plan = TransportPlan(title: "Trip \(store.transportPlans.count + 1)", departure: Date())
        store.transportPlans.append(plan); selectedID = plan.id; settings.tap()
    }
    private func addCrate(_ index: Int) {
        let n = store.transportPlans[index].crates.count + 1
        store.transportPlans[index].crates.append(Crate(label: "Crate \(n)"))
        store.transportPlans[index].confirmed = false
        settings.tap(); toastMsg = store.confirmSave("Crate added")
    }
    private func confirm(_ index: Int) {
        let plan = store.transportPlans[index]
        guard !plan.crates.isEmpty else { toastMsg = "Add a crate first"; settings.tap(); return }
        if plan.loadedCount < plan.crates.count {
            toastMsg = "\(plan.crates.count - plan.loadedCount) crate(s) not loaded"; settings.tap(); return
        }
        store.transportPlans[index].confirmed = true
        if let msg = store.confirmSave("Load confirmed") { settings.success(); toastMsg = msg }
    }
}
