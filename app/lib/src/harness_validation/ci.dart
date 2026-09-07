part of '../harness_validator.dart';

const _evidenceUploadAction =
    'actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02';

/// CI jobs, host build commands, and bounded artifact retention.
extension _HarnessCi on _HarnessChecker {
  void _validateCiWorkflow() {
    const relativePath = '.github/workflows/ci.yml';
    final file = _file(relativePath);
    if (!file.existsSync()) {
      errors.add('缺少持续集成配置：$relativePath');
      return;
    }
    final YamlMap jobs;
    try {
      final document = loadYaml(file.readAsStringSync());
      if (document is! YamlMap || document['jobs'] is! YamlMap) {
        errors.add('$relativePath 必须声明 jobs');
        return;
      }
      jobs = document['jobs'] as YamlMap;
    } on YamlException catch (error) {
      errors.add('$relativePath 的 YAML 无效：${error.message}');
      return;
    }
    final content = file.readAsStringSync();
    for (final required in const [
      'flutter-version: "3.41.9"',
      'run: make bootstrap',
    ]) {
      if (!content.contains(required)) {
        errors.add('$relativePath 缺少必要步骤：$required');
      }
    }
    final checkSteps = (jobs['check'] as YamlMap?)?['steps'];
    if (checkSteps is! YamlList ||
        !checkSteps.whereType<YamlMap>().any(
          (step) => (step['run'] as String?)?.contains('make check') ?? false,
        )) {
      errors.add('$relativePath 的 check Job 缺少 make check');
    }
    _validateCiBuildJob(
      jobs,
      relativePath,
      name: 'android-build',
      runnerPrefix: 'ubuntu-',
      command:
          'TOOL_WORKDIR=app/apps/demo bash scripts/flutter-tool.sh '
          'build apk --debug',
      gateCommand: 'make media-capture-android',
    );
    _validateCiBuildJob(
      jobs,
      relativePath,
      name: 'ios-build',
      runnerPrefix: 'macos-',
      command:
          'TOOL_WORKDIR=app/apps/demo bash scripts/flutter-tool.sh '
          'build ios --debug --no-codesign',
      gateCommand: 'make media-capture-ios',
    );
    _validateCiEvidencePolicy(jobs, relativePath);
  }

  void _validateCiBuildJob(
    YamlMap jobs,
    String path, {
    required String name,
    required String runnerPrefix,
    required String command,
    required String gateCommand,
  }) {
    final job = jobs[name];
    if (job is! YamlMap) {
      errors.add('$path 缺少 $name Job');
      return;
    }
    final runner = job['runs-on'];
    if (runner is! String || !runner.startsWith(runnerPrefix)) {
      errors.add('$path 的 $name 必须使用 $runnerPrefix Runner');
    }
    final steps = job['steps'];
    if (steps is! YamlList ||
        !steps.whereType<YamlMap>().any(
          (step) =>
              (step['run'] as String?)
                  ?.replaceAll('\n', ' ')
                  .contains(command) ??
              false,
        )) {
      errors.add('$path 的 $name 缺少构建命令：$command');
    }
    if (steps is! YamlList ||
        !steps.whereType<YamlMap>().any(
          (step) => (step['run'] as String?)?.contains(gateCommand) ?? false,
        )) {
      errors.add('$path 的 $name 缺少平台专项门禁：$gateCommand');
    }
  }

  void _validateCiEvidencePolicy(YamlMap jobs, String path) {
    final allSteps = jobs.values
        .whereType<YamlMap>()
        .map((job) => job['steps'])
        .whereType<YamlList>()
        .expand((steps) => steps.whereType<YamlMap>());
    if (!allSteps.any(
      (step) =>
          (step['run'] as String?)?.contains('capture-evidence.sh') ?? false,
    )) {
      return;
    }

    for (final jobName in const ['check', 'android-build', 'ios-build']) {
      final job = jobs[jobName];
      final steps = job is YamlMap ? job['steps'] : null;
      if (steps is! YamlList) {
        continue;
      }
      final typedSteps = steps.whereType<YamlMap>().toList(growable: false);
      final captureSteps = typedSteps.where(
        (step) =>
            (step['run'] as String?)?.contains('capture-evidence.sh') ?? false,
      );
      if (captureSteps.isEmpty ||
          captureSteps.any(
            (step) => !(step['run'] as String).contains('--artifact'),
          )) {
        errors.add('$path 的 $jobName 必须通过 capture-evidence 生成完整脱敏 Artifact');
      }
      final uploads = typedSteps
          .where((step) => step['uses'] == _evidenceUploadAction)
          .toList(growable: false);
      if (uploads.length != 1) {
        errors.add('$path 的 $jobName 必须且只能声明一个固定 SHA Artifact 上传步骤');
        continue;
      }
      final upload = uploads.single;
      final settings = upload['with'];
      if (upload['if'] != 'always()' ||
          settings is! YamlMap ||
          settings['retention-days'] != 14 ||
          settings['if-no-files-found'] != 'error' ||
          settings['include-hidden-files'] != false ||
          settings['path'] != r'${{ env.EVIDENCE_ARTIFACT }}') {
        errors.add('$path 的 $jobName Artifact 必须 always 上传、保留 14 天并在缺失时失败关闭');
      }
      final artifactName = settings is YamlMap ? settings['name'] : null;
      if (artifactName is! String ||
          !artifactName.contains(r'${{ github.job }}') ||
          !artifactName.contains(r'${{ github.run_attempt }}')) {
        errors.add('$path 的 $jobName Artifact 名称必须包含 Job 和 run attempt');
      }
    }
  }
}
