# EhPanda Phase 28: Selecting Several Galleries Copy (6 Locales)

All 18 keys (covering `S-01` through `S-15`) were independently drafted from a zero-English facts-only brief plus each locale's shipped EhPanda baseline and reviewed by a second independent native writer per locale (`en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`).

## Confirmed Moves & Reused Keys

- **Confirmed safe to move from `SettingFeature` into `Resources` unchanged:** `my_tags.select`, `my_tags.deselect_all`, `my_tags.move`, `my_tags.remove`. All 6 locales match standard platform labels and fit both Favorites and Downloads selection mode cleanly.
- **S-15 single vs. batch failure toast titles:**
  - `favorites.change_category_failed` already fits both single and batch operations across all 6 locales (`Couldn’t Change Category` / `Kategorie nicht geändert` / `カテゴリーを変更できません` / `카테고리를 변경하지 못함` / `无法更改收藏夹` / `無法變更收藏匣`). Reuse unchanged.
  - `favorites.remove_failed` (`Favorit nicht entfernt`) and `favorites.add_failed` (`Favorit nicht gespeichert`) are grammatically singular in German, so `favorites.remove_batch_failed` and `favorites.add_batch_failed` are provided for batch operations.
- **S-12 split:** Provided separate `downloads.pause_failed_count` and `downloads.resume_failed_count` so a refused Pause or Resume toast names the exact action.
- **S-14 state-aware VoiceOver labels:** Provided `accessibility.switch_to_grid` (shown when currently in list layout) and `accessibility.switch_to_list` (shown when currently in grid layout) so VoiceOver announces the exact destination layout.

## 6-Locale Copy Table & Literal Glosses

### S-01: `selection.count` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: %arg Selected / `other`: %arg Selected | (English locale) |
| `de` | `one`: %arg ausgewählt / `other`: %arg ausgewählt | %arg selected |
| `ja` | %arg件を選択中 | %arg-items selecting |
| `ko` | %arg개 선택됨 | %arg-items selected |
| `zh-Hans` | 已选 %arg 项 | already-selected %arg item(s) |
| `zh-Hant` | 已選取 %arg 項 | already-selected %arg item(s) |

Review note: Converged in en/de/ja/ko; keep_w1 in zh-Hans (compact for 375 pt bar); adopt_w2 in zh-Hant (iOS Taiwan standard 項).

### S-02: `selection.select_galleries` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Select Galleries | (English locale) |
| `de` | Galerien auswählen | Galleries select |
| `ja` | ギャラリーを選択 | galleries select |
| `ko` | 갤러리 선택 | gallery select |
| `zh-Hans` | 选择画廊 | select gallery/galleries |
| `zh-Hant` | 選取畫廊 | select gallery/galleries |

Review note: 6/6 exact convergence.

### S-03: `selection.select_downloads` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Select Downloads | (English locale) |
| `de` | Downloads auswählen | Downloads select |
| `ja` | ダウンロードを選択 | downloads select |
| `ko` | 다운로드 선택 | download select |
| `zh-Hans` | 选择下载项 | select download item(s) |
| `zh-Hant` | 選取下載項目 | select download item(s) |

Review note: 6/6 exact convergence (zh-Hans/zh-Hant use 下载项/下載項目 to avoid verb ambiguity).

### S-04: `favorites.remove_confirmation.title` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: Remove Favorite? / `other`: Remove %arg Favorites? | (English locale) |
| `de` | `one`: Favorit entfernen? / `other`: %arg Favoriten entfernen? | Favorite remove? / %arg favorites remove? |
| `ja` | %arg件をお気に入りから削除しますか？ | %arg-items from-favorites remove-polite-Q? |
| `ko` | 즐겨찾기 %arg개를 삭제할까요? | favorite %arg-items delete-shall-we? |
| `zh-Hans` | 要取消收藏 %arg 个画廊吗？ | want-to unfavorite %arg gallery/galleries Q? |
| `zh-Hant` | 要取消收藏 %arg 個畫廊嗎？ | want-to unfavorite %arg gallery/galleries Q? |

Review note: Converged in de/ja/ko; keep_w1 in en/zh-Hans; adopt_w2 in zh-Hant (consistent 取消收藏 + 畫廊).

### S-05: `favorites.remove_confirmation.message` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: This gallery will be removed from Favorites. / `other`: These %arg galleries will be removed from Favorites. | (English locale) |
| `de` | `one`: Die ausgewählte Galerie wird aus den Favoriten entfernt. / `other`: Die %arg ausgewählten Galerien werden aus den Favoriten entfernt. | The selected gallery is removed from Favorites. / The %arg selected galleries are removed from Favorites. |
| `ja` | 選択した%arg件のギャラリーをお気に入りから削除します。 | selected %arg-items galleries from-favorites remove-polite. |
| `ko` | 선택한 갤러리 %arg개를 즐겨찾기에서 삭제합니다. | selected gallery %arg-items from-Favorites delete. |
| `zh-Hans` | 将从收藏中移除 %arg 个画廊。 | will from favorites remove %arg gallery/galleries. |
| `zh-Hant` | 會從收藏移除 %arg 個畫廊。 | will from favorites remove %arg gallery/galleries. |

Review note: Converged in ja/ko; revised in en (dropped redundant 'your' per interface-writing guidance); adopt_w2 in de (aus den Favoriten); keep_w1 in zh-Hans/zh-Hant (singular-safe without 这/這).

### S-06: `favorites.remove_confirmation.action` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: Remove Favorite / `other`: Remove %arg Favorites | (English locale) |
| `de` | `one`: Favorit entfernen / `other`: %arg Favoriten entfernen | Favorite remove / %arg favorites remove |
| `ja` | %arg件をお気に入りから削除 | %arg-items from-favorites remove |
| `ko` | 즐겨찾기 %arg개 삭제 | favorite %arg-items delete |
| `zh-Hans` | 取消收藏 %arg 个画廊 | unfavorite %arg gallery/galleries |
| `zh-Hant` | 取消收藏 %arg 個畫廊 | unfavorite %arg gallery/galleries |

Review note: Converged in de/ja/ko; keep_w1 in en/zh-Hans; adopt_w2 in zh-Hant.

### S-07: `delete_downloads_count` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: Delete Download? / `other`: Delete %arg Downloads? | (English locale) |
| `de` | `one`: Download löschen? / `other`: %arg Downloads löschen? | Download delete? / %arg downloads delete? |
| `ja` | %arg件のダウンロードを削除しますか？ | %arg-items-of downloads delete-polite-Q? |
| `ko` | 다운로드 %arg개를 삭제할까요? | download %arg-items delete-shall-we? |
| `zh-Hans` | 要删除 %arg 个下载项吗？ | want-to delete %arg download item(s) Q? |
| `zh-Hant` | 要刪除 %arg 個下載項目嗎？ | want-to delete %arg download item(s) Q? |

Review note: 6/6 exact convergence; updates existing DownloadsFeature key in place with proper singular one/other forms.

### S-08: `downloads.delete_confirmation.message_active` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: This will cancel the current download and remove it from this device. / `other`: This will cancel active downloads and remove %arg galleries from this device. | (English locale) |
| `de` | `one`: Der laufende Download wird abgebrochen und die Galerie von diesem Gerät entfernt. / `other`: Laufende Downloads werden abgebrochen und die %arg Galerien von diesem Gerät entfernt. | The running download is canceled and the gallery removed from this device. / Running downloads are canceled and the %arg galleries removed from this device. |
| `ja` | 進行中のダウンロードをキャンセルし、%arg件のギャラリーをこのデバイスから削除します。 | in-progress downloads cancel-and, %arg-items galleries from-this-device delete-polite. |
| `ko` | 진행 중인 다운로드를 취소하고 갤러리 %arg개를 이 기기에서 삭제합니다. | in-progress download cancel-and gallery %arg-items from-this-device delete. |
| `zh-Hans` | 将取消正在进行的下载，并从此设备移除 %arg 个画廊。 | will cancel ongoing download(s) and from this device remove %arg gallery/galleries. |
| `zh-Hant` | 會取消進行中的下載，並從此裝置移除 %arg 個畫廊。 | will cancel ongoing download(s) and from this device remove %arg gallery/galleries. |

Review note: Converged in de/ja/ko; keep_w1 in en/zh-Hans/zh-Hant.

### S-09: `downloads.delete_confirmation.message_inactive` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: This will remove the downloaded gallery from this device. / `other`: This will remove %arg downloaded galleries from this device. | (English locale) |
| `de` | `one`: Die heruntergeladene Galerie wird von diesem Gerät entfernt. / `other`: Die %arg heruntergeladenen Galerien werden von diesem Gerät entfernt. | The downloaded gallery is removed from this device. / The %arg downloaded galleries are removed from this device. |
| `ja` | %arg件のダウンロード済みギャラリーをこのデバイスから削除します。 | %arg-items-of downloaded galleries from-this-device delete-polite. |
| `ko` | 다운로드한 갤러리 %arg개를 이 기기에서 삭제합니다. | downloaded gallery %arg-items from-this-device delete. |
| `zh-Hans` | 将从此设备移除 %arg 个已下载的画廊。 | will from this device remove %arg downloaded gallery/galleries. |
| `zh-Hant` | 會從此裝置移除 %arg 個已下載的畫廊。 | will from this device remove %arg downloaded gallery/galleries. |

Review note: Converged in de/ja/ko; keep_w1 in en/zh-Hans/zh-Hant.

### S-10: `downloads.delete_confirmation.action` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: Delete Download / `other`: Delete %arg Downloads | (English locale) |
| `de` | `one`: Download löschen / `other`: %arg Downloads löschen | Download delete / %arg downloads delete |
| `ja` | %arg件のダウンロードを削除 | %arg-items-of downloads delete |
| `ko` | 다운로드 %arg개 삭제 | download %arg-items delete |
| `zh-Hans` | 删除 %arg 个下载项 | delete %arg download item(s) |
| `zh-Hant` | 刪除 %arg 個下載項目 | delete %arg download item(s) |

Review note: 6/6 exact convergence.

### S-11: `downloads.delete_partial_failed` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: %arg download couldn’t be deleted. / `other`: %arg downloads couldn’t be deleted. | (English locale) |
| `de` | `one`: %arg Download konnte nicht gelöscht werden. / `other`: %arg Downloads konnten nicht gelöscht werden. | %arg download could not be deleted. / %arg downloads could not be deleted. |
| `ja` | %arg件のダウンロードを削除できませんでした。 | %arg-items-of downloads could-not-delete-polite. |
| `ko` | 다운로드 %arg개를 삭제하지 못했습니다. | download %arg-items could-not-delete. |
| `zh-Hans` | 未能删除 %arg 个下载项。 | failed-to delete %arg download item(s). |
| `zh-Hant` | 有 %arg 個下載項目無法刪除。 | there-are %arg download item(s) unable-to-delete. |

Review note: Converged in de/ja/ko/zh-Hant; keep_w1 in en/zh-Hans.

### S-12a: `downloads.pause_failed_count` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: %arg download couldn’t be paused. / `other`: %arg downloads couldn’t be paused. | (English locale) |
| `de` | `one`: %arg Download konnte nicht pausiert werden. / `other`: %arg Downloads konnten nicht pausiert werden. | %arg download could not be paused. / %arg downloads could not be paused. |
| `ja` | %arg件のダウンロードを一時停止できませんでした。 | %arg-items-of downloads could-not-pause-polite. |
| `ko` | 다운로드 %arg개를 일시 정지하지 못했습니다. | download %arg-items could-not-pause. |
| `zh-Hans` | 无法暂停 %arg 个下载项。 | unable-to pause %arg download item(s). |
| `zh-Hant` | 有 %arg 個下載項目無法暫停。 | there-are %arg download item(s) unable-to-pause. |

Review note: Converged in en/de/ja/ko/zh-Hant; keep_w1 in zh-Hans.

### S-12b: `downloads.resume_failed_count` (`DownloadsFeature`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | `one`: %arg download couldn’t be resumed. / `other`: %arg downloads couldn’t be resumed. | (English locale) |
| `de` | `one`: %arg Download konnte nicht fortgesetzt werden. / `other`: %arg Downloads konnten nicht fortgesetzt werden. | %arg download could not be resumed. / %arg downloads could not be resumed. |
| `ja` | %arg件のダウンロードを再開できませんでした。 | %arg-items-of downloads could-not-resume-polite. |
| `ko` | 다운로드 %arg개를 재개하지 못했습니다. | download %arg-items could-not-resume. |
| `zh-Hans` | 无法继续 %arg 个下载项。 | unable-to resume %arg download item(s). |
| `zh-Hant` | 有 %arg 個下載項目無法繼續。 | there-are %arg download item(s) unable-to-resume. |

Review note: Converged in en/de/ja/ko/zh-Hant; keep_w1 in zh-Hans.

### S-13: `accessibility.done_selecting` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Done selecting | (English locale) |
| `de` | Auswahl beenden | selection end |
| `ja` | 選択を完了 | selection complete |
| `ko` | 선택 완료 | selection done |
| `zh-Hans` | 完成选择 | finish selection |
| `zh-Hant` | 完成選取 | finish selection |

Review note: 6/6 exact convergence; zero 'button' word.

### S-14a: `accessibility.switch_to_grid` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Switch to grid layout | (English locale) |
| `de` | Zur Rasterdarstellung wechseln | to-the grid-view switch |
| `ja` | グリッド表示に切り替え | to-grid-view switch |
| `ko` | 격자 보기로 전환 | to-grid-view switch |
| `zh-Hans` | 切换为网格视图 | switch to grid view |
| `zh-Hant` | 切換為格狀顯示 | switch to grid display |

Review note: 6/6 exact convergence; state-aware VoiceOver action label when currently in list layout.

### S-14b: `accessibility.switch_to_list` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Switch to list layout | (English locale) |
| `de` | Zur Listendarstellung wechseln | to-the list-view switch |
| `ja` | リスト表示に切り替え | to-list-view switch |
| `ko` | 목록 보기로 전환 | to-list-view switch |
| `zh-Hans` | 切换为列表视图 | switch to list view |
| `zh-Hant` | 切換為列表顯示 | switch to list display |

Review note: 6/6 exact convergence; state-aware VoiceOver action label when currently in grid layout.

### S-15a: `favorites.remove_batch_failed` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Couldn’t Remove from Favorites | (English locale) |
| `de` | Favoriten nicht entfernt | Favorites not removed |
| `ja` | お気に入りから削除できません | from-favorites cannot-remove |
| `ko` | 즐겨찾기에서 삭제하지 못함 | from-Favorites could-not-remove |
| `zh-Hans` | 无法取消收藏 | unable-to unfavorite |
| `zh-Hant` | 無法取消收藏 | unable-to unfavorite |

Review note: Needed specifically because existing favorites.remove_failed is singular in German ('Favorit nicht entfernt'); the other 5 match existing number-neutral titles.

### S-15b: `favorites.add_batch_failed` (`Resources`)

| Locale | Value | Literal Word-for-Word Gloss |
| :--- | :--- | :--- |
| `en` | Couldn’t Add to Favorites | (English locale) |
| `de` | Favoriten nicht gespeichert | Favorites not saved |
| `ja` | お気に入りに追加できません | to-favorites cannot-add |
| `ko` | 즐겨찾기에 추가하지 못함 | to-Favorites could-not-add |
| `zh-Hans` | 无法添加到收藏 | unable-to add-to-favorites |
| `zh-Hant` | 無法加入收藏 | unable-to add-to-favorites |

Review note: Included for macOS batch Add to Favorites because existing favorites.add_failed is also singular in German ('Favorit nicht gespeichert').
