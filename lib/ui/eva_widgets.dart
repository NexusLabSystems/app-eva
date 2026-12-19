import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Peças visuais reaproveitadas pelas telas (direção C).

/// Faixa roxa do topo, com cantos de baixo arredondados.
class EvaHeaderBand extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const EvaHeaderBand({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 22),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: EvaColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Controle segmentado claro sobre a faixa roxa.
class EvaHeaderSegmented<T> extends StatelessWidget {
  final List<(T, String)> itens;
  final T selecionado;
  final ValueChanged<T> onChanged;

  const EvaHeaderSegmented({
    super.key,
    required this.itens,
    required this.selecionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: EvaColors.headerControl,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (final (valor, rotulo) in itens)
            Expanded(
              child: _SegmentoBotao(
                rotulo: rotulo,
                ativo: valor == selecionado,
                onTap: () => onChanged(valor),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentoBotao extends StatelessWidget {
  final String rotulo;
  final bool ativo;
  final VoidCallback onTap;

  const _SegmentoBotao({
    required this.rotulo,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: ativo,
      child: Material(
        color: ativo ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: ativo ? FontWeight.w700 : FontWeight.w600,
                    color: ativo ? EvaColors.primary : const Color(0xFFE9DFF6),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cartão de número (KPI). Sobre a faixa roxa por padrão; [alerta] usa o
/// vermelho claro.
class EvaKpiCard extends StatelessWidget {
  final String rotulo;
  final String valor;
  final String detalhe;
  final IconData icone;
  final bool alerta;
  final VoidCallback? onTap;

  const EvaKpiCard({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.detalhe,
    required this.icone,
    this.alerta = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = alerta ? EvaColors.dangerSoft : EvaColors.headerCard;
    final borda = alerta ? EvaColors.danger : EvaColors.headerBorder;
    final suave = alerta ? EvaColors.dangerText : EvaColors.onHeaderMuted;
    final forte = alerta ? EvaColors.danger : Colors.white;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borda),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: suave,
                      ),
                    ),
                  ),
                  Icon(icone, size: 18, color: suave),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                valor,
                style: TextStyle(
                  fontFamily: AppTheme.fontHeading,
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: forte,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                detalhe,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: suave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bloco de acesso rápido: ícone num quadrado lilás e o nome embaixo.
class EvaQuickTile extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;

  const EvaQuickTile({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EvaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: EvaColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EvaIconSquare(icone: icone),
              const SizedBox(height: 8),
              Text(
                rotulo,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: EvaColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quadrado lilás com ícone roxo.
class EvaIconSquare extends StatelessWidget {
  final IconData icone;
  final double tamanho;
  final Color fundo;
  final Color cor;

  const EvaIconSquare({
    super.key,
    required this.icone,
    this.tamanho = 40,
    this.fundo = EvaColors.primarySoft,
    this.cor = EvaColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(tamanho * 0.3),
      ),
      child: Icon(icone, size: tamanho * 0.52, color: cor),
    );
  }
}

/// Título de seção (Plus Jakarta Sans 16).
class EvaSectionTitle extends StatelessWidget {
  final String texto;
  final Widget? trailing;

  const EvaSectionTitle(this.texto, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: EvaColors.text,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Tipos de selo.
enum EvaTom { neutro, roxo, sucesso, alerta, perigo }

/// Selo pequeno (risco, situação, status).
class EvaBadge extends StatelessWidget {
  final String texto;
  final EvaTom tom;
  final IconData? icone;

  const EvaBadge(this.texto, {super.key, this.tom = EvaTom.neutro, this.icone});

  /// Selo de risco a partir do texto salvo ("alto", "médio", "baixo"...).
  factory EvaBadge.risco(String? risco) {
    final r = (risco ?? '').toLowerCase().trim();
    if (r.isEmpty) return const EvaBadge('Risco n/i');
    final rotulo = 'Risco ${r[0].toUpperCase()}${r.substring(1)}';
    if (r.contains('alt') || r.contains('extrem')) {
      return EvaBadge(rotulo, tom: EvaTom.perigo);
    }
    if (r.contains('m')) return EvaBadge(rotulo, tom: EvaTom.alerta);
    return EvaBadge(rotulo, tom: EvaTom.sucesso);
  }

  @override
  Widget build(BuildContext context) {
    final (fundo, cor) = switch (tom) {
      EvaTom.neutro => (EvaColors.neutralSoft, EvaColors.textMuted),
      EvaTom.roxo => (EvaColors.primarySoft, EvaColors.primary),
      EvaTom.sucesso => (EvaColors.successSoft, EvaColors.success),
      EvaTom.alerta => (EvaColors.warningSoft, EvaColors.warning),
      EvaTom.perigo => (EvaColors.dangerSoft, EvaColors.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: cor),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: cor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão branco com borda lilás, título com ícone e conteúdo.
class EvaSectionCard extends StatelessWidget {
  final String? titulo;
  final IconData? icone;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  const EvaSectionCard({
    super.key,
    this.titulo,
    this.icone,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: EvaColors.border),
      ),
      child: Container(
        width: double.infinity,
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (titulo != null) ...[
              Row(
                children: [
                  if (icone != null) ...[
                    EvaIconSquare(icone: icone!, tamanho: 32),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      titulo!,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontHeading,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: EvaColors.text,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Linha "rótulo: valor" usada dentro dos cartões.
class EvaInfoRow extends StatelessWidget {
  final String rotulo;
  final String? valor;

  const EvaInfoRow(this.rotulo, this.valor, {super.key});

  @override
  Widget build(BuildContext context) {
    final v = (valor ?? '').trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              rotulo,
              style: const TextStyle(fontSize: 13, color: EvaColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              v.isEmpty ? '—' : v,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: EvaColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensagem de lista vazia ou erro, centralizada.
class EvaEmptyState extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? texto;
  final Widget? acao;

  const EvaEmptyState({
    super.key,
    required this.icone,
    required this.titulo,
    this.texto,
    this.acao,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EvaIconSquare(icone: icone, tamanho: 56),
            const SizedBox(height: 14),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontHeading,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: EvaColors.text,
              ),
            ),
            if (texto != null) ...[
              const SizedBox(height: 6),
              Text(
                texto!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: EvaColors.textMuted,
                ),
              ),
            ],
            if (acao != null) ...[const SizedBox(height: 16), acao!],
          ],
        ),
      ),
    );
  }
}
