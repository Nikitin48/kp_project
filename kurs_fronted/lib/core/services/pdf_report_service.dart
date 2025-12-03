import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:intl/intl.dart';

@injectable
class PdfReportService {
  
  // Загружаем шрифт с поддержкой кириллицы
  static Future<pw.Font> _getCyrillicFont() async {
    final fontData = await rootBundle.load('assets/fonts/roboto-400.ttf');
    return pw.Font.ttf(fontData);
  }
  
  /// Генерирует PDF отчет турнирной таблицы
  Future<Uint8List> generateTournamentTableReport({
    required Competition competition,
    required List<Team> teams,
    required List<Game> games,
  }) async {
    print('📊 PDF: Начинаем генерацию турнирной таблицы');
    print('   - Соревнование: ${competition.competitionName}');
    print('   - Команды: ${teams.length}');
    print('   - Игры: ${games.length}');
    
    final pdf = pw.Document();
    final font = await _getCyrillicFont();

    // Вычисляем статистику команд
    print('📈 PDF: Вычисляем статистику команд...');
    final teamStats = _calculateTeamStats(teams, games);
    print('✅ PDF: Статистика команд вычислена: ${teamStats.length} команд');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Заголовок
              _buildHeader('Отчет турнирной таблицы', font),
              pw.SizedBox(height: 20),
              
              // Информация о турнире
              _buildTournamentInfo(competition, font),
              pw.SizedBox(height: 20),
              
              // Таблица турнирной таблицы
              _buildTournamentTable(teamStats, font),
              pw.SizedBox(height: 20),
              
              // Подпись
              _buildFooter(font),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Генерирует PDF отчет протокола матча
  Future<Uint8List> generateMatchProtocolReport({
    required Game game,
    required List<Statistics> homeTeamStats,
    required List<Statistics> awayTeamStats,
    String? competitionName,
    String? stageName,
    Map<int, String>? teamNameMap, // teamId -> teamName для отображения названий команд
  }) async {
    final pdf = pw.Document();
    final font = await _getCyrillicFont();

    print('📊 PDF: Генерируем протокол матча');
    print('   - Домашняя команда (${game.homeTeamName}): ${homeTeamStats.length} игроков');
    print('   - Гостевая команда (${game.awayTeamName}): ${awayTeamStats.length} игроков');

    // Первая страница: заголовок, информация о матче и таблица домашней команды
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          final children = <pw.Widget>[
            // Заголовок
            _buildHeader('Протокол матча', font),
            pw.SizedBox(height: 20),
            
            // Информация о матче
            _buildMatchInfo(
              game, 
              font, 
              competitionName: competitionName, 
              stageName: stageName,
              homeTeamStats: homeTeamStats,
              awayTeamStats: awayTeamStats,
            ),
            pw.SizedBox(height: 20),
            
            // Статистика домашней команды
            pw.Text(
              '${game.homeTeamName ?? 'Домашняя команда'}',
              style: pw.TextStyle(
                font: font,
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            _buildPlayerStatisticsTable(homeTeamStats, font, teamNameMap: teamNameMap),
          ];
          
          children.add(pw.SizedBox(height: 20));
          children.add(_buildFooter(font));
          
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: children,
          );
        },
      ),
    );

    // Вторая страница: таблица гостевой команды
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          final children = <pw.Widget>[
            // Статистика гостевой команды
            pw.Text(
              '${game.awayTeamName ?? 'Гостевая команда'}',
              style: pw.TextStyle(
                font: font,
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            _buildPlayerStatisticsTable(awayTeamStats, font, teamNameMap: teamNameMap),
          ];
          
          children.add(pw.SizedBox(height: 20));
          children.add(_buildFooter(font));
          
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: children,
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Генерирует PDF отчет статистики игрока
  Future<Uint8List> generatePlayerStatisticsReport({
    required Player player,
    required List<Statistics> statistics,
  }) async {
    final pdf = pw.Document();
    final font = await _getCyrillicFont();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Заголовок
              _buildHeader('Статистика игрока', font),
              pw.SizedBox(height: 20),
              
              // Информация об игроке
              _buildPlayerInfo(player, font),
              pw.SizedBox(height: 20),
              
              // Таблица статистики по играм
              _buildPlayerGamesTable(statistics, font),
              pw.SizedBox(height: 20),
              
              // Итоговая статистика
              _buildPlayerTotalStats(statistics, font),
              pw.SizedBox(height: 20),
              
              // Подпись
              _buildFooter(font),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Генерирует PDF отчет о лучших игроках турнира
  Future<Uint8List> generateTopPlayersReport({
    required Competition competition,
    required List<Statistics> topScorers,
    required List<Statistics> topRebounders,
    required List<Statistics> topAssisters,
    required List<Statistics> topStealers,
    required List<Statistics> topBlockers,
  }) async {
    final pdf = pw.Document();
    final font = await _getCyrillicFont();

    // Первая страница: очки и подборы
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          final children = <pw.Widget>[
            // Заголовок
            _buildHeader('Лучшие игроки турнира', font),
            pw.SizedBox(height: 20),
            
            // Информация о турнире
            _buildTournamentInfo(competition, font),
            pw.SizedBox(height: 20),
          ];
          
          // Таблица лучших бомбардиров (если есть данные)
          if (topScorers.isNotEmpty) {
            children.add(_buildTopPlayersTable('Лучшие по набору очков', topScorers, 'statistics_points', font));
            children.add(pw.SizedBox(height: 15));
          }
          
          // Таблица лучших по подборам (если есть данные)
          if (topRebounders.isNotEmpty) {
            children.add(_buildTopPlayersTable('Лучшие по подборам', topRebounders, 'statistics_rebounds', font));
            children.add(pw.SizedBox(height: 15));
          }
          
          children.add(pw.SizedBox(height: 20));
          children.add(_buildFooter(font));
          
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: children,
          );
        },
      ),
    );

    // Вторая страница: передачи, перехваты и блокшоты
    final hasSecondPageData = topAssisters.isNotEmpty || topStealers.isNotEmpty || topBlockers.isNotEmpty;
    if (hasSecondPageData) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            final children = <pw.Widget>[];
            
            // Таблица лучших по передачам (если есть данные)
            if (topAssisters.isNotEmpty) {
              children.add(_buildTopPlayersTable('Лучшие по передачам', topAssisters, 'statistics_assists', font));
              children.add(pw.SizedBox(height: 15));
            }
            
            // Таблица лучших по перехватам (если есть данные)
            if (topStealers.isNotEmpty) {
              children.add(_buildTopPlayersTable('Лучшие по перехватам', topStealers, 'statistics_steals', font));
              children.add(pw.SizedBox(height: 15));
            }
            
            // Таблица лучших по блокшотам (если есть данные)
            if (topBlockers.isNotEmpty) {
              children.add(_buildTopPlayersTable('Лучшие по блокшотам', topBlockers, 'statistics_blocks', font));
              children.add(pw.SizedBox(height: 15));
            }
            
            children.add(pw.SizedBox(height: 20));
            children.add(_buildFooter(font));
            
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: children,
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  /// Печатает PDF документ
  Future<void> printPdf(Uint8List pdfBytes, String title) async {
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: title,
    );
  }

  /// Сохраняет PDF документ в файл
  Future<String> savePdfToFile(Uint8List pdfBytes, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName.pdf');
    await file.writeAsBytes(pdfBytes);
    return file.path;
  }

  // Вспомогательные методы для построения PDF

  pw.Widget _buildHeader(String title, pw.Font font) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          font: font,
          color: PdfColors.white,
          fontSize: 24,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _buildTournamentInfo(Competition competition, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Турнир: ${competition.competitionName}',
            style: pw.TextStyle(font: font, fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Даты проведения: ${_formatDate(competition.competitionDateBegin)} - ${_formatDate(competition.competitionDateEnd)}',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Место проведения: ${competition.competitionPlace}',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildMatchInfo(Game game, pw.Font font, {String? competitionName, String? stageName, List<Statistics>? homeTeamStats, List<Statistics>? awayTeamStats}) {
    // Формируем счет игры
    String scoreText = '';
    
    print('🏀 PDF: Формируем счет игры');
    print('   - game.homeTeamScore: ${game.homeTeamScore}');
    print('   - game.awayTeamScore: ${game.awayTeamScore}');
    
    if (game.homeTeamScore != null && game.awayTeamScore != null && game.homeTeamScore! > 0 && game.awayTeamScore! > 0) {
      scoreText = '${game.homeTeamScore} : ${game.awayTeamScore}';
      print('   ✅ Используем счет из game: $scoreText');
    } else if (homeTeamStats != null && awayTeamStats != null) {
      // Вычисляем счет из статистики
      int homeScore = homeTeamStats.fold<int>(0, (sum, stat) => sum + stat.statisticsPoints);
      int awayScore = awayTeamStats.fold<int>(0, (sum, stat) => sum + stat.statisticsPoints);
      
      scoreText = '$homeScore : $awayScore';
      print('   ✅ Вычисленный счет из статистики: $scoreText');
    } else {
      scoreText = 'Счет не указан';
      print('   ❌ Не удалось определить счет');
    }
    
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Матч: ${game.homeTeamName} – ${game.awayTeamName}',
            style: pw.TextStyle(font: font, fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          // Счет игры
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  scoreText,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
              ],
            ),
          ),
          if (competitionName != null && competitionName.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Соревнование: $competitionName',
              style: pw.TextStyle(
                font: font,
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue700,
              ),
            ),
          ],
          if (stageName != null && stageName.isNotEmpty && stageName != competitionName) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              'Стадия: $stageName',
              style: pw.TextStyle(
                font: font,
                fontSize: 14,
                color: PdfColors.grey700,
              ),
            ),
          ],
          pw.SizedBox(height: 8),
          pw.Text(
            'Дата: ${game.gameDate != null ? _formatDate(game.gameDate!) : 'Не указана'}',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Место: ${game.gameLocation ?? 'Не указано'}',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          if (game.gameWinnerId != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              'Победитель: ${game.gameWinnerId == game.homeTeamId ? game.homeTeamName : game.awayTeamName}',
              style: pw.TextStyle(
                font: font,
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.green,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildPlayerInfo(Player player, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Статистика игрока: ${player.playerFullName}',
            style: pw.TextStyle(font: font, fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Возраст: ${player.playerAge} лет',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Рост: ${player.playerHeight ?? 'Не указан'} см',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Вес: ${player.playerWeight ?? 'Не указан'} кг',
            style: pw.TextStyle(font: font, fontSize: 14),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTournamentTable(List<TeamStats> teamStats, pw.Font font) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black),
      children: [
        // Заголовок таблицы
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableCell('Команда', isHeader: true, font: font),
            _buildTableCell('Игры', isHeader: true, font: font),
            _buildTableCell('Победы', isHeader: true, font: font),
            _buildTableCell('Поражения', isHeader: true, font: font),
            _buildTableCell('Место', isHeader: true, font: font),
          ],
        ),
        // Данные команд
        ...teamStats.map((stats) => pw.TableRow(
          children: [
            _buildTableCell(stats.teamName, font: font),
            _buildTableCell(stats.games.toString(), font: font),
            _buildTableCell(stats.wins.toString(), font: font),
            _buildTableCell(stats.losses.toString(), font: font),
            _buildTableCell(stats.position.toString(), font: font),
          ],
        )),
      ],
    );
  }

  pw.Widget _buildPlayerStatisticsTable(List<Statistics> statistics, pw.Font font, {Map<int, String>? teamNameMap}) {
    print('📋 _buildPlayerStatisticsTable: ${statistics.length} записей');
    print('   teamNameMap: $teamNameMap');
    
    if (statistics.isEmpty) {
      print('⚠️ Статистика пустая, показываем сообщение');
      return pw.Container(
        padding: const pw.EdgeInsets.all(16),
        child: pw.Text(
          'Нет данных о статистике игроков',
          style: pw.TextStyle(font: font, fontSize: 12, fontStyle: pw.FontStyle.italic),
        ),
      );
    }
    
    print('✅ Создаем таблицу с ${statistics.length} игроками');
    
    // Создаем список строк заранее, чтобы избежать проблем с замыканиями
    final List<pw.TableRow> tableRows = [
      // Заголовок таблицы
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          _buildTableCell('Игрок', isHeader: true, font: font),
          _buildTableCell('Очки', isHeader: true, font: font),
          _buildTableCell('Подборы', isHeader: true, font: font),
          _buildTableCell('Передачи', isHeader: true, font: font),
          _buildTableCell('Блок-шоты', isHeader: true, font: font),
          _buildTableCell('Перехваты', isHeader: true, font: font),
          _buildTableCell('Фолы', isHeader: true, font: font),
        ],
      ),
    ];
    
    // Добавляем строки данных для каждого игрока
    for (final stat in statistics) {
      tableRows.add(
        pw.TableRow(
          children: [
            _buildTableCell(stat.playerName ?? 'Игрок ${stat.playerId}', font: font),
            _buildTableCell('${stat.statisticsPoints}', font: font),
            _buildTableCell('${stat.statisticsRebounds}', font: font),
            _buildTableCell('${stat.statisticsAssists}', font: font),
            _buildTableCell('${stat.statisticsBlocks}', font: font),
            _buildTableCell('${stat.statisticsSteals}', font: font),
            _buildTableCell('${stat.statisticsFouls}', font: font),
          ],
        ),
      );
      
      print('   📝 Добавлена строка: игрок=${stat.playerName}');
    }
    
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(1),
        3: const pw.FlexColumnWidth(1),
        4: const pw.FlexColumnWidth(1),
        5: const pw.FlexColumnWidth(1),
        6: const pw.FlexColumnWidth(1),
      },
      children: tableRows,
    );
  }


  pw.Widget _buildPlayerGamesTable(List<Statistics> statistics, pw.Font font) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black),
      children: [
        // Заголовок таблицы
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _buildTableCell('Дата и время', isHeader: true, font: font),
            _buildTableCell('Очки', isHeader: true, font: font),
            _buildTableCell('Подборы', isHeader: true, font: font),
            _buildTableCell('Передачи', isHeader: true, font: font),
            _buildTableCell('Перехваты', isHeader: true, font: font),
            _buildTableCell('Фолы', isHeader: true, font: font),
          ],
        ),
        // Данные игр
        ...statistics.map((stat) => pw.TableRow(
          children: [
            _buildTableCell(stat.gameDate != null 
                ? '${_formatDate(stat.gameDate!)} ${stat.gameTime ?? ''}'
                : 'Не указана', font: font),
            _buildTableCell(stat.statisticsPoints.toString(), font: font),
            _buildTableCell(stat.statisticsRebounds.toString(), font: font),
            _buildTableCell(stat.statisticsAssists.toString(), font: font),
            _buildTableCell(stat.statisticsSteals.toString(), font: font),
            _buildTableCell(stat.statisticsFouls.toString(), font: font),
          ],
        )),
      ],
    );
  }

  pw.Widget _buildPlayerTotalStats(List<Statistics> statistics, pw.Font font) {
    final totalPoints = statistics.fold<int>(0, (sum, stat) => sum + stat.statisticsPoints);
    final totalRebounds = statistics.fold<int>(0, (sum, stat) => sum + stat.statisticsRebounds);
    final totalAssists = statistics.fold<int>(0, (sum, stat) => sum + stat.statisticsAssists);
    final totalSteals = statistics.fold<int>(0, (sum, stat) => sum + stat.statisticsSteals);
    final totalFouls = statistics.fold<int>(0, (sum, stat) => sum + stat.statisticsFouls);

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blue),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Итоговая статистика за турнир:',
            style: pw.TextStyle(font: font, fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Общие очки: $totalPoints', style: pw.TextStyle(font: font)),
          pw.Text('Общие подборы: $totalRebounds', style: pw.TextStyle(font: font)),
          pw.Text('Общие передачи: $totalAssists', style: pw.TextStyle(font: font)),
          pw.Text('Общие перехваты: $totalSteals', style: pw.TextStyle(font: font)),
          pw.Text('Общие фолы: $totalFouls', style: pw.TextStyle(font: font)),
          pw.SizedBox(height: 8),
          pw.Text('Средние показатели за игру:', style: pw.TextStyle(font: font)),
          pw.Text('Очки: ${(totalPoints / statistics.length).toStringAsFixed(1)}', style: pw.TextStyle(font: font)),
          pw.Text('Подборы: ${(totalRebounds / statistics.length).toStringAsFixed(1)}', style: pw.TextStyle(font: font)),
          pw.Text('Передачи: ${(totalAssists / statistics.length).toStringAsFixed(1)}', style: pw.TextStyle(font: font)),
        ],
      ),
    );
  }

  pw.Widget _buildTopPlayersTable(String title, List<Statistics> statistics, String field, pw.Font font) {
    // Если список пустой, возвращаем пустой виджет
    if (statistics.isEmpty) {
      return pw.SizedBox.shrink();
    }
    
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(font: font, fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.black),
          children: [
            // Заголовок
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _buildTableCell('ФИО Игрока', isHeader: true, font: font),
                _buildTableCell('Показатель', isHeader: true, font: font),
              ],
            ),
            // Данные (топ-5)
            ...statistics.take(5).map((stat) => pw.TableRow(
              children: [
                _buildTableCell(stat.playerName ?? 'Неизвестно', font: font),
                _buildTableCell(_getStatValue(stat, field).toString(), font: font),
              ],
            )),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false, pw.Font? font}) {
    // ВАЖНО: Создаем новую строку для каждого виджета, чтобы избежать проблем с кешированием
    final textValue = String.fromCharCodes(text.runes);
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        textValue,
        style: pw.TextStyle(
          font: font,
          fontSize: isHeader ? 12 : 10,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildFooter(pw.Font font) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      child: pw.Column(
        children: [
          pw.Text(
            'Отчет сгенерирован: ${_formatDate(DateTime.now())}',
            style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Система управления турнирами BasketManager',
            style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  // Вспомогательные методы

  String _formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy').format(date);
  }

  int _getStatValue(Statistics stat, String field) {
    switch (field) {
      case 'statistics_points':
        return stat.statisticsPoints;
      case 'statistics_rebounds':
        return stat.statisticsRebounds;
      case 'statistics_assists':
        return stat.statisticsAssists;
      case 'statistics_steals':
        return stat.statisticsSteals;
      case 'statistics_blocks':
        return stat.statisticsBlocks;
      case 'statistics_fouls':
        return stat.statisticsFouls;
      default:
        return 0;
    }
  }

  List<TeamStats> _calculateTeamStats(List<Team> teams, List<Game> games) {
    print('📈 PDF: Вычисляем статистику команд...');
    print('   - Команды для обработки: ${teams.length}');
    print('   - Игры для обработки: ${games.length}');
    
    final Map<int, TeamStats> teamStatsMap = {};

    // Инициализируем статистику для всех команд
    for (final team in teams) {
      print('   - Инициализируем команду: ${team.teamName} (ID: ${team.id})');
      teamStatsMap[team.id] = TeamStats(
        teamName: team.teamName,
        games: 0,
        wins: 0,
        losses: 0,
        position: 0,
      );
    }

    // Подсчитываем статистику из игр
    print('   - Обрабатываем игры...');
    int processedGames = 0;
    for (final game in games) {
      print('     Игра ID ${game.id}: ${game.homeTeamName} vs ${game.awayTeamName}');
      print('       - homeTeamId: ${game.homeTeamId}');
      print('       - awayTeamId: ${game.awayTeamId}');
      print('       - gameWinnerId: ${game.gameWinnerId}');
      
      if (game.gameWinnerId != null && game.homeTeamId != null && game.awayTeamId != null) {
        final homeTeamStats = teamStatsMap[game.homeTeamId];
        final awayTeamStats = teamStatsMap[game.awayTeamId];

        if (homeTeamStats != null) {
          homeTeamStats.games++;
          if (game.gameWinnerId == game.homeTeamId) {
            homeTeamStats.wins++;
          } else {
            homeTeamStats.losses++;
          }
        }

        if (awayTeamStats != null) {
          awayTeamStats.games++;
          if (game.gameWinnerId == game.awayTeamId) {
            awayTeamStats.wins++;
          } else {
            awayTeamStats.losses++;
          }
        }
        processedGames++;
      } else {
        print('       - Пропускаем игру (нет победителя или команд)');
      }
    }
    print('   - Обработано игр: $processedGames из ${games.length}');

    // Сортируем по количеству побед и присваиваем места
    final sortedStats = teamStatsMap.values.toList()
      ..sort((a, b) => b.wins.compareTo(a.wins));

    for (int i = 0; i < sortedStats.length; i++) {
      sortedStats[i].position = i + 1;
    }

    return sortedStats;
  }
}

// Вспомогательный класс для статистики команд
class TeamStats {
  final String teamName;
  int games;
  int wins;
  int losses;
  int position;

  TeamStats({
    required this.teamName,
    required this.games,
    required this.wins,
    required this.losses,
    required this.position,
  });
}
