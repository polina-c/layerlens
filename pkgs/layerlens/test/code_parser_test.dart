//  Copyright 2023 Google LLC
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.

import 'dart:async';
import 'dart:io';

import 'package:cli_util/cli_util.dart' as cli_util;
import 'package:layerlens/src/code_parser.dart';
import 'package:layerlens/src/model.dart';
import 'package:test/test.dart';

void main() {
  group('collect deps for', () {
    test('example', () async {
      final deps = await collectDeps(rootDir: 'example');
      expect(deps, hasLength(7));
    });

    test('self', () async {
      final deps = await collectDeps(rootDir: '.');
      expect(deps.length, greaterThan(5));
    });

    test(
      'smoke test: cli_util.sdkPath resolves SDK when resolvedExecutable is non-SDK',
      () async {
        final env = Map<String, String>.from(Platform.environment)
          ..['_DART_RESOLVED_EXECUTABLE'] = '/nonexistent/bundle/bin/layerlens';
        final deps = await runZoned(
          () {
            expect(cli_util.sdkPath, isNotNull);
            return collectDeps(rootDir: 'example');
          },
          zoneValues: {cli_util.environmentOverridesKey: env},
        );
        expect(deps, hasLength(7));
      },
    );
  });

  for (final t in _pathTests) {
    test('toDependency, ${t.name}', () {
      final result = toDependency(
        absoluteRootPath: t.absoluteRootPath,
        absoluteLibPath: t.absoluteLibPath,
        importPath: t.importPath,
        packagePrefix: t.packagePrefix,
      );

      expect(result, equals(t.result));
    });
  }
}

class _PathTest {
  final String name;

  final String absoluteRootPath;
  final String absoluteLibPath;
  final String? importPath;
  final String? packagePrefix;

  final Dependency? result;

  _PathTest({
    required this.name,
    required this.absoluteRootPath,
    required this.absoluteLibPath,
    required this.importPath,
    required this.result,
    this.packagePrefix,
  });
}

final _pathTests = [
  _PathTest(
    name: 'local',
    absoluteRootPath: "/root/flutter",
    absoluteLibPath: '/root/flutter/lib/src/consumer.dart',
    importPath: 'dependency.dart',
    result: Dependency(
      consumer: 'lib/src/consumer.dart',
      dependency: 'lib/src/dependency.dart',
    ),
  ),
  _PathTest(
    name: 'package:',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/z/consumer.dart',
    importPath: 'package:dependency/dependency.dart',
    result: null,
  ),
  _PathTest(
    name: 'dart:',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/z/consumer.dart',
    importPath: 'dart:dependency/dependency.dart',
    result: null,
  ),
  _PathTest(
    name: 'subdir',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/lib/consumer.dart',
    importPath: 'a/b/dependency.dart',
    result: Dependency(
      consumer: 'lib/consumer.dart',
      dependency: 'lib/a/b/dependency.dart',
    ),
  ),
  _PathTest(
    name: 'parent',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/lib/src/a/b/consumer.dart',
    importPath: '../../dependency.dart',
    result: Dependency(
      consumer: 'lib/src/a/b/consumer.dart',
      dependency: 'lib/src/dependency.dart',
    ),
  ),
  _PathTest(
    name: 'package, relative',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/lib/src/a/b/consumer.dart',
    importPath: '../../dependency.dart',
    packagePrefix: 'package:thisPackage/',
    result: Dependency(
      consumer: 'lib/src/a/b/consumer.dart',
      dependency: 'lib/src/dependency.dart',
    ),
  ),
  _PathTest(
    name: 'package, dependency',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/lib/src/a/b/consumer.dart',
    importPath: 'package:somePackage1/dependency.dart',
    packagePrefix: 'package:somePackage/',
    result: null,
  ),
  _PathTest(
    name: 'package, absolute',
    absoluteRootPath: "/x/y",
    absoluteLibPath: '/x/y/lib/src/a/b/consumer.dart',
    importPath: 'package:thisPackage/c/dependency.dart',
    packagePrefix: 'package:thisPackage/',
    result: Dependency(
      consumer: 'lib/src/a/b/consumer.dart',
      dependency: 'lib/c/dependency.dart',
    ),
  ),
];
