part of '../harness_validator.dart';

/// Media Capture materialized transfer store and file identity policies.
extension _HarnessMediaCaptureTransferStore on _HarnessChecker {
  void _validateWireTransferStore(Object? value, String path) {
    final store = _capabilityObject(value, '$path transferStore');
    if (store == null) {
      errors.add('$path 必须声明 Adapter-owned transfer store');
      return;
    }
    _validateCapabilityExactKeys(store, const {
      'owner',
      'locatorClassification',
      'exportHandlePolicy',
      'fileUriPolicy',
      'resultPolicy',
      'limits',
      'lifecycle',
      'redaction',
      'fileUriGoldenVectors',
      'fileUriLengthGoldenVectors',
    }, '$path transferStore');
    final handlePolicy = _capabilityObject(
      store['exportHandlePolicy'],
      '$path transferStore.exportHandlePolicy',
    );
    final uriPolicy = _capabilityObject(
      store['fileUriPolicy'],
      '$path transferStore.fileUriPolicy',
    );
    final resultPolicy = _capabilityObject(
      store['resultPolicy'],
      '$path transferStore.resultPolicy',
    );
    final limits = _capabilityObject(
      store['limits'],
      '$path transferStore.limits',
    );
    final lifecycle = _capabilityObject(
      store['lifecycle'],
      '$path transferStore.lifecycle',
    );
    final redaction = _capabilityObject(
      store['redaction'],
      '$path transferStore.redaction',
    );
    if (handlePolicy != null) {
      _validateCapabilityExactKeys(handlePolicy, const {
        'ownerScope',
        'generator',
        'minimumEntropyBits',
        'format',
        'minLength',
        'maxLength',
        'lookup',
        'reuse',
        'crossAttachmentUse',
        'logging',
      }, '$path transferStore.exportHandlePolicy');
    }
    if (uriPolicy != null) {
      _validateCapabilityExactKeys(uriPolicy, const {
        'scheme',
        'serialization',
        'lengthUnit',
        'percentEncodingHexCase',
        'maxLength',
        'absolutePath',
        'normalizedPath',
        'emptyHostOnly',
        'rejectUserInfo',
        'rejectPort',
        'rejectQuery',
        'rejectFragment',
        'rejectDotSegments',
        'rejectUnescapedNonAscii',
        'rejectIllegalOrOverlongPercentEncoding',
      }, '$path transferStore.fileUriPolicy');
    }
    if (resultPolicy != null) {
      _validateCapabilityExactKeys(resultPolicy, const {
        'maxByteLength',
        'photoContentType',
        'videoContentType',
        'durationFieldId',
        'integrityFieldId',
        'integrityAlgorithm',
        'integrityEncoding',
        'integrityRequired',
      }, '$path transferStore.resultPolicy');
    }
    if (limits != null) {
      _validateCapabilityExactKeys(limits, const {
        'maxFileBytes',
        'ttlSeconds',
        'maxActiveExportsPerEngineAttachment',
        'maxActiveBytesPerEngineAttachment',
        'releaseTombstoneSeconds',
        'maxReleaseTombstones',
        'releaseTombstoneOverflow',
      }, '$path transferStore.limits');
    }
    if (lifecycle != null) {
      _validateCapabilityExactKeys(lifecycle, const {
        'materializeOrder',
        'releaseOrder',
        'inflightCleanupOrder',
        'activeExportCleanupOrder',
        'restartSweepOrder',
        'cleanupTriggers',
        'releasePendingDuplicatePolicy',
        'releaseTombstoneHitOutcome',
        'releaseUnknownOrExpiredOutcome',
        'deleteFailurePolicy',
        'sourceLeasePolicy',
      }, '$path transferStore.lifecycle');
    }
    if (store['owner'] != 'adapter_owned_app_private_cache_transfer_root' ||
        store['locatorClassification'] != 'sensitive_local_locator') {
      errors.add('$path transferStore 必须由 Adapter 私有 cache root 持有');
    }
    if (handlePolicy?['ownerScope'] != 'engine_attachment' ||
        handlePolicy?['generator'] != 'cryptographically_secure_random' ||
        handlePolicy?['minimumEntropyBits'] != 128 ||
        handlePolicy?['format'] != 'base64url_no_padding' ||
        handlePolicy?['minLength'] != 22 ||
        handlePolicy?['maxLength'] != 64 ||
        handlePolicy?['lookup'] != 'strict_registry_lookup' ||
        handlePolicy?['reuse'] != 'forbidden' ||
        handlePolicy?['crossAttachmentUse'] !=
            'reject_materialized_media_invalid' ||
        handlePolicy?['logging'] != 'redact') {
      errors.add(
        '$path transferStore export handle 必须有 128-bit CSPRNG 与 attachment 隔离',
      );
    }
    if (uriPolicy?['scheme'] != 'file' ||
        uriPolicy?['serialization'] != 'ascii_percent_encoded' ||
        uriPolicy?['lengthUnit'] != 'ascii_code_units' ||
        uriPolicy?['percentEncodingHexCase'] != 'uppercase' ||
        uriPolicy?['maxLength'] != 4096 ||
        uriPolicy?['absolutePath'] != true ||
        uriPolicy?['normalizedPath'] != true ||
        uriPolicy?['emptyHostOnly'] != true ||
        uriPolicy?['rejectUserInfo'] != true ||
        uriPolicy?['rejectPort'] != true ||
        uriPolicy?['rejectQuery'] != true ||
        uriPolicy?['rejectFragment'] != true ||
        uriPolicy?['rejectDotSegments'] != true ||
        uriPolicy?['rejectUnescapedNonAscii'] != true ||
        uriPolicy?['rejectIllegalOrOverlongPercentEncoding'] != true) {
      errors.add('$path transferStore 必须固定 canonical private file URI 边界');
    }
    if (resultPolicy?['maxByteLength'] != 52428800 ||
        resultPolicy?['photoContentType'] != 'image/jpeg' ||
        resultPolicy?['videoContentType'] != 'video/mp4' ||
        resultPolicy?['durationFieldId'] != 'duration_millis' ||
        resultPolicy?['integrityFieldId'] != 'integrity_sha256' ||
        resultPolicy?['integrityAlgorithm'] != 'sha256' ||
        resultPolicy?['integrityEncoding'] != 'lowercase_hex_64' ||
        resultPolicy?['integrityRequired'] != false) {
      errors.add(
        '$path transferStore result 必须闭合 MIME、长度、duration 和 optional SHA-256',
      );
    }
    if (limits?['maxFileBytes'] != 52428800 ||
        limits?['ttlSeconds'] != 300 ||
        limits?['maxActiveExportsPerEngineAttachment'] != 4 ||
        limits?['maxActiveBytesPerEngineAttachment'] != 104857600 ||
        limits?['releaseTombstoneSeconds'] != 300 ||
        limits?['maxReleaseTombstones'] != 4096 ||
        limits?['releaseTombstoneOverflow'] !=
            'reject_transfer_store_overloaded_without_eviction') {
      errors.add('$path transferStore 必须固定容量、TTL 与有界 tombstone');
    }
    if (lifecycle?['releasePendingDuplicatePolicy'] !=
            'join_claimed_cleanup_without_new_reservation_or_side_effects' ||
        lifecycle?['releaseTombstoneHitOutcome'] !=
            'materialized_media_released' ||
        lifecycle?['releaseUnknownOrExpiredOutcome'] !=
            'materialized_media_invalid' ||
        lifecycle?['deleteFailurePolicy'] !=
            'retain_registry_entry_active_capacity_and_tombstone_reservation_retry_same_claim_bounded_without_success' ||
        lifecycle?['sourceLeasePolicy'] !=
            'materialize_and_release_export_do_not_release_source_media') {
      errors.add('$path transferStore 必须固定幂等 release 与 source lease 边界');
    }
    final cleanupTriggers =
        _capabilityStringSet(
          lifecycle?['cleanupTriggers'],
          '$path transferStore.cleanupTriggers',
        ) ??
        <String>{};
    if (!_wireJsonEquals(lifecycle?['materializeOrder'], const [
          'validate_request',
          'reserve_transfer_capacity',
          'create_random_temp_target',
          'invoke_capability_with_adapter_sink',
          'atomic_commit_file',
          'register_export_before_flutter_completion',
        ]) ||
        !_wireJsonEquals(lifecycle?['releaseOrder'], const [
          'validate_export_handle',
          'atomically_claim_cleanup_and_reserve_release_tombstone',
          'delete_transfer_file',
          'remove_export_registry_entry',
          'release_transfer_capacity',
          'record_release_tombstone',
          'complete_flutter_once',
        ]) ||
        !_wireJsonEquals(lifecycle?['inflightCleanupOrder'], const [
          'close_transfer_generation',
          'cancel_capability_export_and_sink',
          'delete_partial_transfer_file',
          'release_transfer_capacity',
          'complete_flutter_once',
        ]) ||
        !_wireJsonEquals(lifecycle?['activeExportCleanupOrder'], const [
          'mark_export_cleanup_pending',
          'delete_transfer_file',
          'remove_export_registry_entry',
          'release_transfer_capacity',
        ]) ||
        !_wireJsonEquals(lifecycle?['restartSweepOrder'], const [
          'close_transfer_generation',
          'delete_all_files_under_private_transfer_root',
          'reset_transfer_registry_and_capacity',
          'open_transfer_generation',
        ]) ||
        !_sameStringSet(cleanupTriggers, const {
          'flutter_completion_failed',
          'engine_detach',
          'app_restart',
          'ttl_expired',
          'cancel',
          'late_capability_result',
        })) {
      errors.add(
        '$path transferStore cleanup 必须覆盖 commit、release、active export、restart、detach、TTL、cancel 和 late result',
      );
    }
    final forbiddenSinks =
        _capabilityStringSet(
          redaction?['forbiddenSinks'],
          '$path transferStore.redaction.forbiddenSinks',
        ) ??
        <String>{};
    final forbiddenDetailKeys =
        _capabilityStringSet(
          redaction?['forbiddenDetailKeys'],
          '$path transferStore.redaction.forbiddenDetailKeys',
        ) ??
        <String>{};
    if (!_sameStringSet(forbiddenSinks, const {
          'logs',
          'error_details',
          'event_payloads',
          'messages',
          'fixtures',
          'routes',
          'analytics',
          'persistent_storage',
        }) ||
        !forbiddenDetailKeys.containsAll(const {
          'fileUri',
          'exportHandle',
          'path',
          'uri',
          'handle',
          'underlyingError',
        })) {
      errors.add('$path transferStore 必须禁止 locator 进入日志、错误、事件、Fixture 和持久化');
    }
    final vectors = _wireObjectsById(
      store['fileUriGoldenVectors'],
      'id',
      '$path transferStore.fileUriGoldenVectors',
    );
    const Map<String, ({String uri, bool valid, String reason})>
    expectedVectors = {
      'absolute_no_authority': (
        uri:
            'file:///var/mobile/Containers/Data/Application/app/Library/Caches/media-transfer/a.bin',
        valid: true,
        reason: 'absolute_normalized_empty_host',
      ),
      'localhost_authority_rejected': (
        uri:
            'file://localhost/var/mobile/Containers/Data/Application/app/Library/Caches/media-transfer/a.bin',
        valid: false,
        reason: 'non_empty_host',
      ),
      'relative_path_rejected': (
        uri: 'file:media-transfer/a.bin',
        valid: false,
        reason: 'not_absolute',
      ),
      'single_slash_absolute_rejected': (
        uri: 'file:/data/user/0/app/cache/media-transfer/a.bin',
        valid: false,
        reason: 'non_canonical_authority_form',
      ),
      'port_rejected': (
        uri: 'file://:123/data/user/0/app/cache/media-transfer/a.bin',
        valid: false,
        reason: 'port',
      ),
      'dot_segment_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/../a.bin',
        valid: false,
        reason: 'dot_segment',
      ),
      'encoded_dot_segment_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/%2E%2E/a.bin',
        valid: false,
        reason: 'encoded_dot_segment',
      ),
      'query_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a.bin?x=1',
        valid: false,
        reason: 'query',
      ),
      'fragment_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a.bin#x',
        valid: false,
        reason: 'fragment',
      ),
      'userinfo_rejected': (
        uri: 'file://user@/data/user/0/app/cache/media-transfer/a.bin',
        valid: false,
        reason: 'userinfo',
      ),
      'overlong_percent_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/%C0%AF.bin',
        valid: false,
        reason: 'illegal_percent_encoding',
      ),
      'invalid_percent_triplet_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/%GG.bin',
        valid: false,
        reason: 'illegal_percent_encoding',
      ),
      'encoded_slash_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a%2Fb.bin',
        valid: false,
        reason: 'encoded_path_separator',
      ),
      'encoded_backslash_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a%5Cb.bin',
        valid: false,
        reason: 'encoded_path_separator',
      ),
      'nul_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a%00.bin',
        valid: false,
        reason: 'control_character',
      ),
      'control_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/a%0A.bin',
        valid: false,
        reason: 'control_character',
      ),
      'raw_unicode_rejected': (
        uri: 'file:///data/user/0/app/cache/media-transfer/照片.jpg',
        valid: false,
        reason: 'unescaped_non_ascii',
      ),
      'percent_encoded_unicode_accepted': (
        uri:
            'file:///data/user/0/app/cache/media-transfer/%E7%85%A7%E7%89%87.jpg',
        valid: true,
        reason: 'ascii_percent_encoded_unicode',
      ),
    };
    if (!_sameStringSet(vectors.keys.toSet(), expectedVectors.keys.toSet())) {
      errors.add('$path transferStore 必须声明三端共享 file URI golden vectors');
    }
    for (final entry in vectors.entries) {
      final vector = entry.value;
      _validateCapabilityExactKeys(vector, const {
        'id',
        'uri',
        'valid',
        'reason',
      }, '$path file URI vector ${entry.key}');
      final expected = expectedVectors[entry.key];
      if (expected == null ||
          vector['uri'] != expected.uri ||
          vector['valid'] != expected.valid ||
          vector['reason'] != expected.reason) {
        errors.add('$path file URI vector ${entry.key} 未闭合法恶意样本');
      }
    }
    final lengthVectors = _wireObjectsById(
      store['fileUriLengthGoldenVectors'],
      'id',
      '$path transferStore.fileUriLengthGoldenVectors',
    );
    const expectedLengthVectors = {
      'maximum_length_accepted': (
        totalLength: 4096,
        valid: true,
        reason: 'maximum_length',
      ),
      'over_maximum_length_rejected': (
        totalLength: 4097,
        valid: false,
        reason: 'over_maximum_length',
      ),
    };
    if (!_sameStringSet(
      lengthVectors.keys.toSet(),
      expectedLengthVectors.keys.toSet(),
    )) {
      errors.add('$path transferStore 必须声明 4096/4097 file URI 长度边界');
    }
    for (final entry in lengthVectors.entries) {
      final vector = entry.value;
      _validateCapabilityExactKeys(vector, const {
        'id',
        'totalLength',
        'valid',
        'reason',
      }, '$path file URI length vector ${entry.key}');
      final expected = expectedLengthVectors[entry.key];
      if (expected == null ||
          vector['totalLength'] != expected.totalLength ||
          vector['valid'] != expected.valid ||
          vector['reason'] != expected.reason) {
        errors.add('$path file URI length vector ${entry.key} 未闭合 4096 字符上限');
      }
    }
  }
}
