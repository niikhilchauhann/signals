import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/core/ui/ui.dart';
import '/features/news/presentation/news_widgets.dart' show openArticle;

/// Official places to check IPO allotment. The registrar handling an issue
/// is named in its prospectus (RHP).
const _registrars = [
  (
    'KFin Technologies',
    'Registrar for many large IPOs',
    'https://ipostatus.kfintech.com/',
  ),
  (
    'MUFG Intime (Link Intime)',
    'Registrar for many mainboard and SME IPOs',
    'https://in.mpms.mufg.com/Initial_Offer/public-issues.html',
  ),
  (
    'Bigshare Services',
    'Registrar for many SME IPOs',
    'https://ipo.bigshareonline.com/IPO_Status.html',
  ),
  (
    'BSE application status',
    'Works for any IPO listed on BSE',
    'https://www.bseindia.com/investors/appli_check.aspx',
  ),
];

void showAllotmentChecker(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  builder: (context) {
    final t = context.type;
    final p = context.palette;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Check IPO allotment', style: t.headline),
            const SizedBox(height: 6),
            Text(
              'Allotment is usually announced one working day after the '
              'issue closes. Open the registrar named in the IPO\'s documents '
              'and enter your PAN or application number there.',
              style: t.dim(t.bodySmall),
            ),
            const SizedBox(height: 16),
            for (final (name, detail, url) in _registrars)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => openArticle(context, url),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      IconTile(
                        icon: PhosphorIconsRegular.shieldCheck,
                        color: p.accent,
                        size: 36,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: t.titleSmall),
                            Text(detail, style: t.dim(t.caption)),
                          ],
                        ),
                      ),
                      PhosphorIcon(
                        PhosphorIconsBold.arrowSquareOut,
                        color: p.textDim,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'These are official sites; Signals never asks for your PAN.',
              style: t.dim(t.caption),
            ),
          ],
        ),
      ),
    );
  },
);
