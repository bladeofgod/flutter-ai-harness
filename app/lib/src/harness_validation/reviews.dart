part of '../harness_validator.dart';

const _reviewProfiles = [
  'code-reviewer',
  'harness-reviewer',
  'contract-reviewer',
];

const _readOnlyReviewAgents = {..._reviewProfiles, 'security-reviewer'};

const _codeReviewWorkKinds = {
  'flutter',
  'dart-client',
  'native',
  'bridge-adapter',
  'integration',
  'quality-gate',
};

const _contractReviewWorkKinds = {'capability-contract', 'bridge-contract'};

const _legacyReviewSnapshotDigests = {
  'add-session-reset-registration-disposal':
      '9f88b9d11840cc3aefa7c801098e0c7dd341b934a5ad107fb1d3a89d3963b6bc',
  'add-workspace-dependency-consumption-checker':
      '13d0474134839e9a523c131193449848cf4a34fa3bd484c58097b2275b8e3387',
  'bound-test-evidence-retention':
      '27ca608b91e530330e77767f288de90405c3653d60af7c987c5bf947d3d3f92f',
  'clarify-adoption-verification-evidence':
      'c5bced0f656f52d9f1dda6d4ab025985774ef14ebeefc94823937f35db6d140c',
  'codex-native-adapters':
      '4cb0a396d848f63c01e105c92b69d6cefa5bac66a8f6fd0081e08622c463b445',
  'deduplicate-catalog-wishlist-assets':
      '9a24f50a14632f3bd5a9e51d33de87825ed71cb28b9a04b65a768fea6ad5dbd0',
  'define-media-capture-wire-generation':
      '3931c1d0bb70b97630ceefaa37e85f8266c5d4bf4fe358f9a452c81d23bf68f6',
  'demo-foundation-services':
      '542c801c68fcca60afebe0b6ee70c0df7398a3cb6e3c9a663d93d3897541409b',
  'demo-stateless-auth-policy':
      '822eb4e5daa2cc3f1dd93b790bde0fdfbe479d4455d1d26ade4bfc7aef056645',
  'extract-harness-validator-library':
      '1eccfaae41a17818f87916ea2ceef139b23cf3b97a72739fe5e0ba25fdd31671',
  'fix-hook-fixture-safe-cleanup':
      '4ebce0b7765ce1f27ac94caa55d296f3aa63d65f69ccd1f680ed8c8dcdbeebc2',
  'flutter-media-preview-components':
      '38d958f5345ebf0394e1aa15e913a521f088d0139a1047beb74d45c5064c52b5',
  'flutter-media-resource-architecture':
      'ac9502cd0e6db434c292a4c8a9e4c527bd1e2821b435687efab0e1ec62ba7c93',
  'flutter-media-resource-foundation':
      'd43a550c5913a9977cdf7e68246277babda1686291078ee97208636d452bd597',
  'generate-media-capture-android-wire-codec':
      '5e6f1304302c133972d2de9d00a78165846498aebaad9cbcb8a04f747a8b32b5',
  'generate-media-capture-dart-wire-codec':
      '63dc258a1e9a06daf274e8a95248cf81fd4912a6be68fdc7766789d109c6fb81',
  'generate-media-capture-ios-wire-codec':
      '769909e5aab06a4a81d49af25b3ec6053d72c5c34334f38ecacb1840614f41df',
  'harness-static-check':
      '5506df34832cee3958319024580e57fb4417618ab3e0c8ea304381e38adba811',
  'integrate-media-capture-generated-wire-contract':
      '62ef107107f19a96436e394a00984d0f1c035a08c6ef5632bdaec8ed60b21675',
  'measure-android-catalog-wishlist-asset-baseline':
      '77a7e6af8ca976ab59b40aec3308fd3fba65f077d499dc0ac0e7069ed37e8c6b',
  'media-capture-android-bridge-adapter':
      'da625097654946a4fb67f73885fb760b8dfe94b3b2c9a576f68e8285f74d6749',
  'media-capture-android-core':
      '31216ad9493eed3d6be404befc60ea4cc4bf2706498da499125ff971fd47e9ad',
  'media-capture-android-export-bridge-adapter':
      'c60069647c37aa35983edc25c0d6ac5515eea4d59e665074ff4e06f3b0c57310',
  'media-capture-android-export-core':
      'b75255ff1de08fe02130768857e892d500dd71bc8b1f9dec1832d52f68288490',
  'media-capture-android-flutter-presentation-dismissal':
      'b3a3a99d1c843907437b3514e87c505160e20749b2fbad8fc94767fbe2f9e6a5',
  'media-capture-android-host-integration':
      'f9d9c6b21fc2144c314001dfc25d54e309665ef432fcc107035cd18a8f96ac27',
  'media-capture-android-native-ui':
      '1762de82a625b3d0c0085d337d8e04f541e904c0d61ea6e263e22a783e1f803d',
  'media-capture-android-presentation-dismiss-bridge-adapter':
      '54869d2e358f517ac037e4557dab9d85dbe6527196f55d059dedf1ce6cb5a7c3',
  'media-capture-android-quality-gate':
      'cbef31e386738229c1be5603cff626d36705c152e3683bd5a71e41ca8c5c5ca6',
  'media-capture-android-transfer-publish-compatibility-correction':
      '353a60392005324ac5f2395f294f554c01da93c73c2aa63a1e51a26606cd8156',
  'media-capture-android-transfer-store-file-identity-correction':
      '0d9d4b9f2a7fdaebe92b9ec67f1ae5f1fdec54c380a781ac0cbb7e0e16f268f2',
  'media-capture-bridge-contract':
      'a7e19acb888e0ca89e5d7b09dde5551801bd0b3af0bc4b7458912f690f76ccdb',
  'media-capture-capability-contract':
      '9bc9bdfa15db9135fff4ea286d0afc7c33cf16345b65838e7ac3e63531c899e2',
  'media-capture-cross-runtime-integration':
      '0079e85553da70d46d9a4647aeaec8ba101b83ff6d740fc95f7dbda5ba9cc2ff',
  'media-capture-dart-client':
      '2f287af771af82cb12f0d778dfde6b2c16bf06c8bd58f1cbffedd9f0040687df',
  'media-capture-export-capability-evolution':
      'babc05b80cf9a0238ae409c8e82f52c30d0bf68b39578bd1be1abf6084fe3336',
  'media-capture-export-dart-client':
      'aa834905ba1885b91464f4c8dcd2baceebb99abd9bc7413d7ecc492b1979b70e',
  'media-capture-export-wire-evolution':
      '4b265019c9b5a10e1c60fbd943f5891e0213a4df68e67d4a03f3375c00ab8adb',
  'media-capture-flutter-package-registration':
      'e401b03da2b8e54ff9edb76e72595aafd18c06ec579225ada8f660a7ef2f8ba7',
  'media-capture-flutter-presentation-dismiss-integration':
      'a8ff1a56750a234ae09fa439a7c8c509c093aff28f954348b67af914d6f19c7f',
  'media-capture-ios-bridge-adapter':
      'eaae678b72691a5ea5b6ef71b51091ac261024915b3c80fb09e80b26652af2e3',
  'media-capture-ios-bridge-presentation-main-actor-correction':
      '786f09a5da6cc1d3434a75a8eba225e4cee721ad8893ae9b3ce3b85034a770b5',
  'media-capture-ios-camera-switch-correction':
      '42c03bdc7b4dbd1c2627a320913b7d5e6eec46dc3f4270fa5b0fb0dfa5452f43',
  'media-capture-ios-capture-platform-sendable-correction':
      '622227416272c8cdc2a573dcec4719ebc84df3723bef7469e78262f633d8b789',
  'media-capture-ios-cleanup-terminal-outcomes':
      '0bd48ca69eda169115e163c411b1768e6a7268691a4afdb1410b50a9a0483eb3',
  'media-capture-ios-core':
      '8783d9f630ff5b98986e3724a5ef0b90ff6761aba8a090e972686e827c46d45c',
  'media-capture-ios-dismiss-wire-support':
      '2815ac9bb4c8db076ac8987bdf8976726f74be9b0e9bfee2ec5136e62bc6d854',
  'media-capture-ios-export-bridge-adapter':
      '4bdd125149c2a9542a7165447c50656fbd6ca17830691bf07d8b032dec8a99ba',
  'media-capture-ios-export-core':
      '0a4a8401e4e1ce3126e4b42ec6745efab301a1a1618552857aa8284a877d047f',
  'media-capture-ios-native-ui':
      '77a45b842984be840774e80c65feeb31638e2f8b5487b985f5f8fbe4087b71ca',
  'media-capture-ios-quality-gate':
      '5af07731a4ecab15fc469b5923e49636f3eb07c685b2c4aead40c60db7d12a0c',
  'media-capture-ios-swiftpm-host-architecture':
      '0673ca2f2c44433946998a5dc42d74a0c6312e5a1410c61ced0815e0619bcc20',
  'media-capture-ios-transfer-store-startup-preparation-stability-correction':
      '73683f601260267f0cdc8b43d40d7fb5b80d8b2b48bfc532a014dbb92570c692',
  'media-capture-ios-ui-lifecycle-sendable-correction':
      'cd0996788414847190359503b7cefe8a55885501c26556bc31a3caf8762e9861',
  'media-capture-ios-ui-public-waiter-stability-correction':
      'e5d40b9ac23216fe104f8bc66c7a996ffbf595c039bd74166974d1d68c776ab5',
  'media-capture-native-ui-flow-wire-evolution':
      '179eb5603a3cf55d3464138ed0cb23d5f150f6c723781e18b7c8a686f192d476',
  'media-capture-presentation-dismiss-dart-client':
      '7b2888064637c8962c3cd9545de52b40feda20cf512ac3987438c8ad98ee09e9',
  'media-capture-render-surface-capability-evolution':
      'c883edb3faceba1ed8f78bd2c4513e301b047483cb47e47c2e4257cb61ab79d6',
  'media-capture-thumbnail-capability-evolution':
      '04919658d03118296445a62480311e4034afd679626177bed4f17ec78511537a',
  'media-capture-wire-v2-capability-v3-compatibility':
      'c5bb902ebe27bf108f9a6db5dd5c0ce733e6bc2c39fd71b2794cda538aa7fdeb',
  'migrate-harness-fixtures-to-dart-tests':
      '62386238bd8aed529cde3d6b523a1baff86b598391e167c0e3a704725665d9ad',
  'mobile-platform-hosts':
      '5c781f3496a9fdf58a9c5e05b2b313c0697303ef54fc3108a45768f9dc64be8b',
  'native-harness-agent-standards':
      '7389f29e360a2b22df7c265c47b398aec46685a0fc018b01f96cbf20cfad8397',
  'native-harness-architecture-foundation':
      '6b9dfe43e6cc33790db3aea980b97bb50d2c15d587d2a62f52df267d748bd22f',
  'native-harness-bootstrap-gate':
      'd545f8a38f2711a24bc57095f1cc48f072212848d4f2639333468caa000ac865',
  'preserve-archived-review-snapshots':
      '374002ca814138a42462d8492b13093e23e8a686d8ba40fcc55e18910aa60ba4',
  'project-review-optimization-planning':
      'ad774e3ad438229782924ebdac4a7bbe40fad8d551947c50bb0c1cc0ef8f2eb3',
  'remove-unused-workspace-dependencies':
      '86cd9a0907ff21cacf524fc256313ff1687e422c4db36beba7a3182d2941aada',
  'repository-architecture-gates':
      '2608752d41bd551f2eab5898e15bd877f6ed6664628a1be2ab7c48bffc3bf478',
  'shoppe-auth-local-foundation':
      '77613b9c4d445bcf33ef9c9c5503bfe36f88ffef970a0f266aa322845e0ebf1e',
  'shoppe-camera-search-media-capture':
      'e40a2361690a5d35292616df113776f093a5dac899768a02fc2cc6e6c871e985',
  'shoppe-cart-tab':
      '161e680d2db3030ad184074788c14072708a591babfac2d836617b63809e34ee',
  'shoppe-categories-tab':
      '84f0235b73c038f121706eae785268364d18451213ce03ea370e16d17ae74b68',
  'shoppe-checkout-payment-flow':
      '86e321ade5077628e517bdb8f1b3ee00e3c425a9352d34c0f7da0f2619129d58',
  'shoppe-login-recovery-flow':
      'e3c9b1fc5202a8f737d0fb2ed33e8b73f2c40c5dc45fe9777f91cc35b3fa2cf9',
  'shoppe-main-navigation-shell':
      '5868a9bb12d43b5c2af29b06add9a2c3f53f043305f840158b1398d740a6b98f',
  'shoppe-order-review-media-capture':
      'bc64d0c3be4a975653433b63842d5b85eeba27f771168fc61dd256648cbe8f06',
  'shoppe-orders-activity-reviews':
      '3f4c2064bc2e780fba9524ddecbd03436296b647fd99c263dee407a66d072103',
  'shoppe-product-details-reviews':
      'b35336175c529066747f6f2c7156d0a265b3bdcce5d56055c7d5e6b9499525f3',
  'shoppe-profile-dashboard':
      '8c4c7028339d729d3a2aa41f2881c1fef78091e60124d1e8a3a9ac46550613ee',
  'shoppe-promotions-live-stories':
      '5e3827bbdb323d719dc70505f9dce54bc5899c2e2849faa3c591b6e94d8ba367',
  'shoppe-registration-flow':
      '37972718151107b1e2316419f299b3f19d1fe7193f9097bc81286df98aa9a19b',
  'shoppe-rewards-vouchers':
      'fa36ff8fbe77cff710bdbf2b28ffdca004e51b340ef42b207dc5e6757173d6a9',
  'shoppe-search-and-image-search':
      'ad7ce56ee36466bbe1bc9cb04da7bd42a632ad959d8d852f70ed2b55f9228ffa',
  'shoppe-settings-payment-addresses':
      '24de8c98c00b999cf85f1550cb83ca59c0c95e119c4cbd0ccef1de5478fb97da',
  'shoppe-settings-profile-preferences':
      '3c40b4598b26e7ff9ff69b1a659a9698d51d81ca7231934ee4db163772b2ebd6',
  'shoppe-shop-home-catalog':
      '8027257ba67061f4695484df009f0e1ee2ff9eedec0ae9a2641e8530816b4231',
  'shoppe-support-chat':
      '850a437347d34aa56983d5ad9c087744668d585957e0b97e9a63c2ae23bcd85d',
  'shoppe-support-media-resource-preview':
      'e9be84944661141658234250ded5a04354f5c72cf8b26394ef2f4df6d763837e',
  'shoppe-welcome-start-screen':
      'aa74ebb0c0b2de31d02dc8653b686edaf3698ce21a26fa631286de2fcc570bdd',
  'shoppe-wishlist-recently-viewed':
      'b0f300fa72a1058fb08a818af9df824e4c88cbbaab5dc2361b0b8ce34143811c',
  'test-evidence-sanitization':
      '859514e387acfb54caa9c26b0b4f5156043a96cddbbc98ab2bbf7ce5bc6488b1',
  'verify-android-catalog-wishlist-asset-size':
      '4082f4b2733aec2851ec7ed9b271e1c62dd82ed536b5b27c2208b34f2869156e',
  'workspace-dependency-contract':
      '5c522ff181e29c76c39f3b1edcafdbf0c1ff2dd27cb854ce600c4513cb2d2231',
};

// This routed task completed before Gate Evidence became mandatory.
const _legacyEvidenceOnlyTaskSlugs = {'route-reviews-by-work-kind'};

List<String> _reviewProfilesFor(Iterable<String> workKinds) {
  final kinds = workKinds.toSet();
  final selected = <String>{};
  if (kinds.intersection(_codeReviewWorkKinds).isNotEmpty) {
    selected.add('code-reviewer');
  }
  if (kinds.contains('harness')) {
    selected.add('harness-reviewer');
  }
  if (kinds.intersection(_contractReviewWorkKinds).isNotEmpty) {
    selected.add('contract-reviewer');
  }
  if (selected.isEmpty &&
      kinds.intersection(const {'documentation', 'planning'}).isNotEmpty) {
    selected.add('contract-reviewer');
  }
  return [
    for (final profile in _reviewProfiles)
      if (selected.contains(profile)) profile,
  ];
}

/// Review routing, security binding, and immutable legacy exceptions.
extension _HarnessReviews on _HarnessChecker {
  bool _isFrozenLegacyReviewSnapshot(File task, String slug) {
    final expectedDigest = _legacyReviewSnapshotDigests[slug];
    if (expectedDigest == null) {
      return false;
    }
    final taskPath = 'docs/tasks/done/$slug.md';
    final reviewPath = 'docs/reviews/execute-$slug.md';
    if (_relative(task) != taskPath || !_isRegularRepositoryFile(reviewPath)) {
      return false;
    }
    final bytes = <int>[];
    for (final path in [taskPath, reviewPath]) {
      bytes
        ..addAll(utf8.encode(path))
        ..add(0)
        ..addAll(_file(path).readAsBytesSync())
        ..add(0);
    }
    return sha256.convert(bytes).toString() == expectedDigest;
  }

  void _validatePassedTaskReview(
    File task,
    String slug,
    String reviewPath, {
    required String label,
    bool requireImplementationBinding = false,
    List<String>? expectedReviewProfiles,
    bool allowLegacyReview = false,
  }) {
    final review = _file(reviewPath);
    final reviewType = FileSystemEntity.typeSync(
      review.path,
      followLinks: false,
    );
    if (reviewType == FileSystemEntityType.notFound) {
      errors.add('${_relative(task)} 归档前缺少 $label：$reviewPath');
    } else if (!_isRegularRepositoryFile(reviewPath)) {
      errors.add('$reviewPath 必须是仓库内普通非符号链接文件');
    } else {
      final metadata = _frontmatter(review);
      if (metadata != null) {
        if (metadata['task'] != slug) {
          errors.add('$reviewPath 的 task 必须是 $slug');
        }
        if (metadata['status'] != 'passed' ||
            metadata['p0'] != 0 ||
            metadata['p1'] != 0) {
          errors.add('$reviewPath 必须声明 passed 且 P0/P1 为 0');
        }
        if (requireImplementationBinding) {
          _validateSecurityReviewBinding(reviewPath, metadata);
        } else {
          _validateRoutedReview(
            reviewPath,
            review.readAsStringSync(),
            metadata,
            expectedReviewProfiles,
            allowLegacy: allowLegacyReview,
          );
        }
      }
    }
  }

  void _validateRoutedReview(
    String reviewPath,
    String content,
    YamlMap metadata,
    List<String>? expectedProfiles, {
    required bool allowLegacy,
  }) {
    final hasFormat = metadata.containsKey('reviewFormat');
    final hasProfiles = metadata.containsKey('reviewProfiles');
    if (!hasFormat && !hasProfiles && allowLegacy) {
      return;
    }
    if (metadata['reviewFormat'] != 'routed-v1') {
      errors.add('$reviewPath 的 routed Review 必须声明 reviewFormat: routed-v1');
    }

    final rawProfiles = metadata['reviewProfiles'];
    if (rawProfiles is! YamlList ||
        rawProfiles.isEmpty ||
        rawProfiles.any((profile) => profile is! String)) {
      errors.add('$reviewPath 的 reviewProfiles 必须是非空 Profile 字符串列表');
      return;
    }
    final profiles = rawProfiles.cast<String>();
    if (profiles.toSet().length != profiles.length) {
      errors.add('$reviewPath 的 reviewProfiles 不得重复');
    }
    final unknown = profiles.toSet().difference(_reviewProfiles.toSet());
    if (unknown.isNotEmpty) {
      errors.add('$reviewPath 的 reviewProfiles 包含未知值：${unknown.join(', ')}');
    }
    if (expectedProfiles == null) {
      errors.add('$reviewPath 的 routed Review 缺少可推导 Profile 的任务 workKinds');
    } else if (!_sameOrderedValues(profiles, expectedProfiles)) {
      errors.add(
        '$reviewPath 的 reviewProfiles 必须按 workKinds 映射为 '
        '${expectedProfiles.join(', ')}',
      );
    }

    final sectionProfiles = RegExp(
      '^## (${_reviewProfiles.map(RegExp.escape).join('|')})\$',
      multiLine: true,
    ).allMatches(content).map((match) => match.group(1)!).toList();
    if (!_sameOrderedValues(sectionProfiles, profiles)) {
      errors.add('$reviewPath 的 Reviewer 分节必须按 reviewProfiles 精确声明');
    }

    for (final profile in profiles.where(_reviewProfiles.contains)) {
      final section = RegExp(
        '^## ${RegExp.escape(profile)}\$',
        multiLine: true,
      ).allMatches(content).toList(growable: false);
      if (section.length != 1) {
        errors.add('$reviewPath 必须且只能包含一个 ## $profile 分节');
        continue;
      }
      final sectionStart = section.single.end;
      final nextSection = RegExp(
        r'^##\s+',
        multiLine: true,
      ).firstMatch(content.substring(sectionStart));
      final sectionEnd = nextSection == null
          ? content.length
          : sectionStart + nextSection.start;
      final sectionContent = content.substring(sectionStart, sectionEnd);
      if (!RegExp(
        '^ownerProfile: ${RegExp.escape(profile)}\$',
        multiLine: true,
      ).hasMatch(sectionContent)) {
        errors.add('$reviewPath 的 ## $profile 分节必须声明 ownerProfile: $profile');
      }
    }

    for (final match in RegExp(
      r'^ownerProfile:\s*(\S+)\s*$',
      multiLine: true,
    ).allMatches(content)) {
      final owner = match.group(1)!;
      if (!_reviewProfiles.contains(owner) || !profiles.contains(owner)) {
        errors.add('$reviewPath 包含未声明的 ownerProfile：$owner');
      }
    }
  }

  void _validateSecurityReviewBinding(String reviewPath, YamlMap metadata) {
    final rawFiles = metadata['implementationFiles'];
    if (rawFiles is! YamlList ||
        rawFiles.isEmpty ||
        rawFiles.any((path) => path is! String || path.trim().isEmpty)) {
      errors.add('$reviewPath 的任务门禁报告必须声明非空 implementationFiles');
      return;
    }

    final files = rawFiles.cast<String>();
    if (files.map(canonicalImplementationPathKey).toSet().length !=
        files.length) {
      errors.add('$reviewPath 的 implementationFiles 不得重复');
      return;
    }
    if (files.any((path) {
      final key = canonicalImplementationPathKey(path);
      return key == 'docs/reviews' || key.startsWith('docs/reviews/');
    })) {
      errors.add('$reviewPath 的 implementationFiles 不得包含 Review 报告自身');
      return;
    }
    if (files.any((path) => !isCanonicalImplementationPath(path))) {
      errors.add('$reviewPath 的 implementationFiles 必须使用规范的仓库相对正斜杠路径');
      return;
    }

    final declaredDigest = metadata['implementationDigest'];
    if (declaredDigest is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(declaredDigest)) {
      errors.add('$reviewPath 必须声明小写 SHA-256 implementationDigest');
    }
  }
}
