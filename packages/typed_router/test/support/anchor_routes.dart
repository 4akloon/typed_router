// The routes and tree of the RouteAnchor tests: home with a detail under
// it, offers on the root navigator, and tabs of a feed and a profile.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:typed_router/typed_router.dart';

import 'anchor_fixtures.dart';

class HomeRoute extends TypedRoute<void> {
  const HomeRoute();

  @override
  List<Object?> get fields => const [];
}

class DetailRoute extends TypedRoute<void> {
  const DetailRoute();

  @override
  List<Object?> get fields => const [];
}

/// A page on the root navigator, shown as its [name].
class OfferRoute extends TypedRoute<void> {
  const OfferRoute(this.name);

  final String name;

  @override
  List<Object?> get fields => [name];
}

class FeedBranch {}

class ProfileBranch {}

class FeedRoute extends TypedRoute<void> {
  const FeedRoute();

  @override
  List<Object?> get fields => const [];
}

/// A page in the feed tab's navigator, shown as its [name].
class FeedItemRoute extends TypedRoute<void> {
  const FeedItemRoute(this.name);

  final String name;

  @override
  List<Object?> get fields => [name];
}

class ProfileTabRoute extends TypedRoute<void> {
  const ProfileTabRoute();

  @override
  List<Object?> get fields => const [];
}

/// The tabs' shell as its builder last got it, to switch tabs from a test.
class ShellHolder {
  StatefulShell? shell;
}

/// Home with a detail, offers, and tabs of a feed and a profile; every
/// screen a [ProbeScreen].
List<TreeNode<NoParentRoute>> anchorRoutes(
  ShellHolder shells, {
  FutureOr<bool> Function(
    BuildContext context,
    OfferRoute route,
    TypedRouterState target,
  )?
  onExit,
}) => [
  RouteNode<HomeRoute>(
    build: (context, home) => const ProbeScreen('home'),
    children: [
      RouteNode<DetailRoute>(
        build: (context, detail) => const ProbeScreen('detail'),
      ).withParent((detail) => const HomeRoute()),
    ],
  ),
  RouteNode<OfferRoute>(
    build: (context, offer) => ProbeScreen(offer.name),
    onExit: onExit,
  ),
  StatefulShellNode(
    builder: (context, state, shell) => shells.shell = shell,
    branches: [
      BranchNode<FeedBranch>(
        initial: const FeedRoute(),
        children: [
          RouteNode<FeedRoute>(
            build: (context, feed) => const ProbeScreen('feed'),
            children: [
              RouteNode<FeedItemRoute>(
                build: (context, item) => ProbeScreen(item.name),
              ).withParent((item) => const FeedRoute()),
            ],
          ),
        ],
      ),
      BranchNode<ProfileBranch>(
        initial: const ProfileTabRoute(),
        children: [
          RouteNode<ProfileTabRoute>(
            build: (context, profile) => const ProbeScreen('profile'),
          ),
        ],
      ),
    ],
  ),
];
