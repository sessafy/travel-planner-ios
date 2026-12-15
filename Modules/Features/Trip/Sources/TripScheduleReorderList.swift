//
//  TripScheduleReorderList.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI
import UIKit

/// 계획자가 고른 날의 장소 목록. 오른쪽 손잡이로 끌어 순서를 바꾸고, 왼쪽으로 밀어 일정에서 뺀다(결정 D1, D2).
///
/// iOS 17 SwiftUI 에는 편집 모드 없이 손잡이로만 끄는 목록이 없어 이 영역만 `UICollectionView` 리스트로 그린다.
/// 바깥 `ScrollView` 안에 있으므로 스스로 스크롤하지 않는다. 내용 높이는 `contentHeight` 로 올리고,
/// 쓰는 쪽이 그 값으로 `.frame(height:)` 를 건다(위험 R3 대응).
/// `sizeThatFits` 에서 직접 배치해 재면 셀 안의 SwiftUI 행이 SwiftUI 레이아웃 도중에 다시 그려져 앱이 멈춘다.
/// 행 모양은 SwiftUI `TripScheduleRow` 를 `UIHostingConfiguration` 으로 그대로 쓰고, 손잡이는 셀 accessory 가 그린다.
///
/// 편집할 수 있을 때만 쓴다(읽기 전용 일정은 `TripScheduleList` 가 SwiftUI 스택으로 그린다).
/// 순서와 빼기는 바깥에 알리기만 한다. 데이터는 바깥(`TripDetailViewModel`)이 바꾼 값이 다시 들어와야 바뀐다.
/// 스와이프의 휴지통은 행을 지우지 않고 스와이프만 닫는다. 확인 팝업이 "삭제" 된 뒤 다시 읽어 빠진다.
struct TripScheduleReorderList: UIViewRepresentable {
    let places: [TripSchedulePlace]
    /// 배치된 내용 높이. 컬렉션 뷰가 셀 크기를 정할 때마다 바뀐다.
    @Binding var contentHeight: CGFloat
    /// 순서 저장이 진행 중이다. 끝날 때까지 끌기를 시작하지 않는다(결정 D8).
    var isReorderLocked = false
    /// 손잡이로 옮겨 놓았을 때. 그날 항목 전체를 새 순서로 넘긴다.
    var onReorder: ([ScheduleItemID]) -> Void = { _ in }
    /// 휴지통을 누르거나 끝까지 밀었을 때.
    var onRemove: (TripSchedulePlace) -> Void = { _ in }
    /// VoiceOver 의 위로(-1)·아래로(+1) 옮기기.
    var onMove: (ScheduleItemID, Int) -> Void = { _, _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(list: self)
    }

    func makeUIView(context: Context) -> UICollectionView {
        let coordinator = context.coordinator
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.showsSeparators = false
        configuration.backgroundColor = .clear
        configuration.trailingSwipeActionsConfigurationProvider = { [weak coordinator] indexPath in
            coordinator?.swipeActions(at: indexPath)
        }
        let collectionView = UICollectionView(
            frame: .zero,
            collectionViewLayout: UICollectionViewCompositionalLayout.list(using: configuration)
        )
        collectionView.isScrollEnabled = false
        collectionView.allowsSelection = false
        collectionView.backgroundColor = .clear
        coordinator.attach(to: collectionView, theme: context.environment.theme)
        return collectionView
    }

    func updateUIView(_: UICollectionView, context: Context) {
        context.coordinator.update(list: self, theme: context.environment.theme)
    }
}

// MARK: - Coordinator

/// 구조체 본문이 길어져(type_body_length) Coordinator 와 상수를 같은 파일 확장으로 둔다.
extension TripScheduleReorderList {
    @MainActor
    final class Coordinator {
        init(list: TripScheduleReorderList) {
            self.list = list
        }

        private var list: TripScheduleReorderList
        private var theme = Theme.standard
        private weak var collectionView: UICollectionView?
        private var dataSource: UICollectionViewDiffableDataSource<Int, ScheduleItemID>?
        private var placesByID: [ScheduleItemID: TripSchedulePlace] = [:]
        /// 끄는 중에 들어와 미뤄 둔 데이터가 있다. 놓은 뒤에 반영한다.
        private var hasPendingUpdate = false
        /// 손잡이로 잡고 있는 항목. 셀 상태(`isReordering`)로 안다.
        /// 손잡이 끌기는 드래그 앤 드롭 세션이 아니라 `hasActiveDrag` 로는 알 수 없다.
        private var reorderingItemID: ScheduleItemID?
        /// 이번 끌기를 시작할 때의 순서와 바깥에 알린 순서. 놓은 뒤 할 일을 정하고 지운다.
        private var startedOrder: [ScheduleItemID]?
        private var reportedOrder: [ScheduleItemID]?
        /// 놓았는데 순서를 아직 바깥에 알리지 않았다(`.waitForReport`). 이 사이 입력은 옛 순서라 미룬다.
        private var isAwaitingReport = false
        private var contentSizeObservation: NSKeyValueObservation?

        func attach(to collectionView: UICollectionView, theme: Theme) {
            self.collectionView = collectionView
            self.theme = theme
            typealias Registration = UICollectionView.CellRegistration<UICollectionViewListCell, ScheduleItemID>
            let registration = Registration { [weak self] cell, indexPath, itemID in
                self?.configure(cell, at: indexPath, itemID: itemID)
            }
            let dataSource = UICollectionViewDiffableDataSource<Int, ScheduleItemID>(
                collectionView: collectionView
            ) { collectionView, indexPath, itemID in
                collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: itemID)
            }
            dataSource.reorderingHandlers.canReorderItem = { [weak self] _ in
                guard let self else { return false }
                return !list.isReorderLocked
            }
            dataSource.reorderingHandlers.didReorder = { [weak self] transaction in
                self?.didReorder(to: transaction.finalSnapshot.itemIdentifiers)
            }
            self.dataSource = dataSource
            // 셀이 스스로 크기를 정하면 내용 크기가 바뀐다. SwiftUI 갱신 도중일 수 있어 다음 차례에 올린다.
            contentSizeObservation = collectionView.observe(\.contentSize) { [weak self] _, _ in
                Task { @MainActor [weak self] in
                    self?.reportContentHeight()
                }
            }
            update(list: list, theme: theme)
        }

        func update(list: TripScheduleReorderList, theme: Theme) {
            self.list = list
            self.theme = theme
            placesByID = Dictionary(list.places.map { ($0.id, $0) }) { first, _ in first }
            applyLatest()
        }

        /// 휴지통 하나. `.destructive` 는 확인 전에 행이 지워지는 애니메이션으로 이어질 수 있어 쓰지 않는다.
        func swipeActions(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
            guard let itemID = dataSource?.itemIdentifier(for: indexPath),
                  let place = placesByID[itemID]
            else { return nil }
            let action = UIContextualAction(style: .normal, title: nil) { [weak self] _, _, completion in
                self?.list.onRemove(place)
                // 행은 확인 팝업의 "삭제" 뒤 다시 읽기로만 빠진다. 여기서는 스와이프만 닫는다.
                completion(false)
            }
            action.image = UIImage(systemName: Symbol.trash)
            action.backgroundColor = UIColor(theme.colors.danger)
            action.accessibilityLabel = String(localized: "일정에서 빼기", bundle: .module)
            let configuration = UISwipeActionsConfiguration(actions: [action])
            configuration.performsFirstActionWithFullSwipe = true
            return configuration
        }

        private func didReorder(to itemIDs: [ScheduleItemID]) {
            reportedOrder = itemIDs
            // 기다리던 알림이 왔다. 뒤따르는 처리가 컬렉션 뷰 상태로 막혀도 입력이 계속 미뤄지지 않게 여기서 푼다.
            isAwaitingReport = false
            list.onReorder(itemIDs)
            // 끌기 처리가 끝난 뒤에 다시 그린다. 바뀐 순서는 바깥이 새 값을 넘겨 `update` 로 맞춘다.
            Task { @MainActor [weak self] in
                self?.finishReorder()
            }
        }

        /// 셀의 끌기 상태가 바뀔 때. 손을 놓으면(같은 자리에 놓아 `didReorder` 가 오지 않아도) 놓은 뒤 처리를 한다.
        private func reorderingStateChanged(itemID: ScheduleItemID, isReordering: Bool) {
            if isReordering {
                if reorderingItemID == nil {
                    // 앞선 끌기의 값이 지워지지 못했어도 이번 판단에 섞이지 않게 새로 시작한다.
                    startedOrder = dataSource?.snapshot().itemIdentifiers
                    reportedOrder = nil
                    isAwaitingReport = false
                }
                reorderingItemID = itemID
            } else if reorderingItemID == itemID {
                reorderingItemID = nil
                Task { @MainActor [weak self] in
                    self?.finishReorder()
                }
            }
        }

        /// 손으로 잡고 있거나 컬렉션 뷰가 끌기 처리를 끝내지 않았다.
        private var isDragging: Bool {
            guard let collectionView else { return false }
            return reorderingItemID != nil || collectionView.hasActiveDrag || collectionView.hasUncommittedUpdates
        }

        /// 새 입력을 미뤄야 한다. 놓은 뒤 순서 알림을 기다리는 동안도 포함한다.
        private var isReordering: Bool {
            isDragging || isAwaitingReport
        }

        /// 끌기 처리가 끝난 뒤. `didReorder` 와 셀 상태 변화가 둘 다 부를 수 있어 두 번 불려도 된다.
        /// - Parameter retriesLeft: 컬렉션 뷰가 아직 끌기를 커밋 중이라 막혔을 때 다음 차례에 다시 해 볼 횟수.
        ///   막힌 채 끝나면 미룬 입력과 번호 다시 매기기가 다음 입력까지 밀린다(리뷰 R4-1).
        private func finishReorder(retriesLeft: Int = Reorder.finishRetryLimit) {
            guard let dataSource else { return }
            guard !isDragging else {
                guard let next = TripScheduleReorderUpdate.AfterDrop.retriesAfterBlock(
                    isHandleHeld: reorderingItemID != nil,
                    retriesLeft: retriesLeft
                ) else { return }
                // 놓기 애니메이션 동안 막혀 있을 수 있어 바로 다음 차례가 아니라 간격을 두고 다시 본다.
                Task { @MainActor [weak self] in
                    do {
                        try await Task.sleep(for: .milliseconds(Reorder.finishRetryIntervalMilliseconds))
                    } catch {
                        // 이 Task 는 저장하지 않아 취소될 일이 없다. 화면이 사라진 경우는 아래 weak self 가 막는다.
                        return
                    }
                    self?.finishReorder(retriesLeft: next)
                }
                return
            }
            let decision = TripScheduleReorderUpdate.AfterDrop.decide(
                dropped: dataSource.snapshot().itemIdentifiers,
                latest: list.places.map(\.id),
                started: startedOrder,
                reported: reportedOrder,
                hasPendingUpdate: hasPendingUpdate
            )
            isAwaitingReport = decision.defersNextInput
            if isAwaitingReport {
                return
            }
            startedOrder = nil
            reportedOrder = nil
            hasPendingUpdate = false
            switch decision {
            case .renumber:
                var snapshot = dataSource.snapshot()
                snapshot.reconfigureItems(snapshot.itemIdentifiers)
                dataSource.apply(snapshot, animatingDifferences: false)
            case .applyLatest:
                applyLatest()
            case .waitForReport:
                // 위에서 돌아갔다.
                break
            }
        }

        /// 지금 입력으로 스냅샷을 맞춘다. 끄는 중이면 미룬다.
        private func applyLatest() {
            guard let dataSource else { return }
            let itemIDs = list.places.map(\.id)
            let decision = TripScheduleReorderUpdate.onInput(
                current: dataSource.snapshot().itemIdentifiers,
                next: itemIDs,
                isReordering: isReordering
            )
            switch decision {
            case .deferUntilDrop:
                hasPendingUpdate = true
            case let .apply(animated, reconfiguring):
                hasPendingUpdate = false
                var snapshot = NSDiffableDataSourceSnapshot<Int, ScheduleItemID>()
                snapshot.appendSections([Section.places])
                snapshot.appendItems(itemIDs, toSection: Section.places)
                snapshot.reconfigureItems(reconfiguring)
                dataSource.apply(snapshot, animatingDifferences: animated)
            }
        }

        private func reportContentHeight() {
            guard let collectionView else { return }
            let height = collectionView.collectionViewLayout.collectionViewContentSize.height
            guard abs(height - list.contentHeight) > Layout.heightTolerance else { return }
            list.contentHeight = height
        }

        private func configure(_ cell: UICollectionViewListCell, at indexPath: IndexPath, itemID: ScheduleItemID) {
            guard let place = placesByID[itemID] else {
                cell.contentConfiguration = nil
                return
            }
            let count = dataSource?.snapshot().numberOfItems ?? 0
            let index = indexPath.item
            let list = list
            cell.backgroundConfiguration = .clear()
            cell.directionalLayoutMargins = .zero
            cell.configurationUpdateHandler = { [weak self] _, state in
                self?.reorderingStateChanged(itemID: itemID, isReordering: state.isReordering)
            }
            cell.contentConfiguration = UIHostingConfiguration {
                TripScheduleRow(
                    number: index + 1,
                    place: place,
                    showsConnector: index < count - 1,
                    showsHandle: false
                )
                .accessibilityActions {
                    moveActions(itemID: itemID, place: place, index: index, count: count, list: list)
                }
                .environment(\.theme, theme)
            }
            .margins(.all, 0)
            var options = UICellAccessory.ReorderOptions()
            options.tintColor = UIColor(theme.colors.textTertiary)
            options.showsVerticalSeparator = false
            cell.accessories = [.reorder(displayed: .always, options: options)]
        }

        /// VoiceOver 동작(결정 D10). 첫 행은 위로, 마지막 행은 아래로 옮길 수 없다.
        /// 순서 저장이 진행 중이면 옮기기를 숨긴다(눌러도 받지 않으므로). 잠김이 풀리면 셀을 다시 구성해 돌아온다.
        @ViewBuilder
        private func moveActions(
            itemID: ScheduleItemID,
            place: TripSchedulePlace,
            index: Int,
            count: Int,
            list: TripScheduleReorderList
        ) -> some View {
            if index > 0, !list.isReorderLocked {
                Button(String(localized: "위로 옮기기", bundle: .module)) { list.onMove(itemID, -1) }
            }
            if index < count - 1, !list.isReorderLocked {
                Button(String(localized: "아래로 옮기기", bundle: .module)) { list.onMove(itemID, 1) }
            }
            Button(String(localized: "일정에서 빼기", bundle: .module)) { list.onRemove(place) }
        }
    }

    private enum Section {
        static let places = 0
    }

    private enum Symbol {
        static let trash = "trash"
    }

    private enum Reorder {
        /// 놓은 뒤 처리가 컬렉션 뷰 커밋에 막혔을 때 다시 해 보는 횟수. 끝없이 돌지 않게 둔다.
        static let finishRetryLimit = 3
        /// 다시 시도하는 간격. 횟수와 곱해 놓기 애니메이션(약 0.25초)보다 길게 둔다.
        static let finishRetryIntervalMilliseconds = 150
    }

    private enum Layout {
        /// 이보다 작은 높이 차이는 알리지 않는다(소수점 반올림으로 갱신이 되풀이되지 않게).
        static let heightTolerance: CGFloat = 0.5
    }
}
