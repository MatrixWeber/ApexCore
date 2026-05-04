import 'package:flutter/material.dart';
import 'package:apex_core/src/models/apex_asset.dart';
import 'package:apex_core/src/ui/common.dart';
import 'package:apex_core/src/ui/widgets/asset_media.dart';

class AssetDetailScreen extends StatelessWidget {
  const AssetDetailScreen({super.key, required this.asset});

  final ApexAsset asset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Asset detail')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          AspectRatio(
            aspectRatio: 4 / 5,
            child: AssetMedia(
              asset: asset,
              active: true,
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ApexPill(
                label: asset.type == AssetType.motion ? 'Motion' : 'Image',
                icon: asset.type == AssetType.motion
                    ? Icons.play_arrow_rounded
                    : Icons.image_outlined,
              ),
              if (asset.isFeatured) const ApexPill(label: 'Featured'),
              if (asset.isPaid)
                ApexPill(
                  label: '${asset.price.toStringAsFixed(2)} ${asset.currency}',
                  icon: Icons.euro_rounded,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            asset.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          if (asset.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              asset.description,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                    height: 1.45,
                  ),
            ),
          ],
          if (asset.categories.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Categories',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in asset.categories)
                  ApexPill(label: category),
              ],
            ),
          ],
          if (asset.packageUrl.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Card(
              child: ListTile(
                leading: Icon(Icons.inventory_2_outlined),
                title: Text('Package URL ready'),
                subtitle: Text('Payment and download gating are post-MVP.'),
                trailing: Icon(Icons.lock_outline),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
