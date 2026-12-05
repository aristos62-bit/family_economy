import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/amount_parser.dart';

void main() {
  group('parseAmountInput (γραμματική εισόδου)', () {
    test('δέχεται ελληνικό κόμμα και τελεία χιλιάδων', () {
      expect((parseAmountInput('1.234,56') as AmountValid).value, 1234.56);
      expect((parseAmountInput('1500,5') as AmountValid).value, 1500.5);
      expect((parseAmountInput('1500') as AmountValid).value, 1500);
      expect((parseAmountInput('1.500') as AmountValid).value, 1500);
    });

    test('κενό → AmountEmpty', () {
      expect(parseAmountInput(''), isA<AmountEmpty>());
      expect(parseAmountInput('   '), isA<AmountEmpty>());
    });

    test('μη αναγνώσιμο → AmountInvalid(format)', () {
      final result = parseAmountInput('abc');
      expect(result, isA<AmountInvalid>());
      expect((result as AmountInvalid).error, AmountError.format);
    });

    test('1.5 απορρίπτεται (η τελεία δεν είναι δεκαδικό στην είσοδο)', () {
      expect(parseAmountInput('1.5'), isA<AmountInvalid>());
    });

    test('υπερβολικά δεκαδικά → tooManyDecimals', () {
      final result = parseAmountInput('1,234');
      expect(result, isA<AmountInvalid>());
      expect((result as AmountInvalid).error, AmountError.tooManyDecimals);
      expect(
        (parseAmountInput('1,234', maxDecimals: 3) as AmountValid).value,
        1.234,
      );
    });

    test('αρνητικό επιτρέπεται σε επίπεδο γραμματικής', () {
      expect((parseAmountInput('-5,5') as AmountValid).value, -5.5);
    });

    test('AUD-050: αρχικά μηδενικά → AmountInvalid(format)', () {
      for (final text in const [
        '0.500',
        '0.001',
        '01.500',
        '000.500',
        '007',
        '00',
        '00,5',
        '-007',
      ]) {
        final result = parseAmountInput(text, maxDecimals: 3);
        expect(result, isA<AmountInvalid>(), reason: text);
        expect(
          (result as AmountInvalid).error,
          AmountError.format,
          reason: text,
        );
      }
    });

    test('AUD-050: το μηδέν ως ακέραιο μέρος παραμένει έγκυρο', () {
      expect((parseAmountInput('0') as AmountValid).value, 0);
      expect((parseAmountInput('0,5') as AmountValid).value, 0.5);
      expect((parseAmountInput('-0,5') as AmountValid).value, -0.5);
      expect(
        (parseAmountInput('0,001', maxDecimals: 3) as AmountValid).value,
        0.001,
      );
      expect((parseAmountInput('10') as AmountValid).value, 10);
      expect((parseAmountInput('100.000') as AmountValid).value, 100000);
    });
  });

  group('validateAmountInput (πολιτικές πεδίων)', () {
    test('moneyRequired: υποχρεωτικό, θετικό, όριο 1 δισ.', () {
      expect(
        (validateAmountInput('', AmountFieldPolicy.moneyRequired)
                as AmountInvalid)
            .error,
        AmountError.required,
      );
      expect(
        (validateAmountInput('0', AmountFieldPolicy.moneyRequired)
                as AmountInvalid)
            .error,
        AmountError.zero,
      );
      expect(
        (validateAmountInput('-1', AmountFieldPolicy.moneyRequired)
                as AmountInvalid)
            .error,
        AmountError.negative,
      );
      expect(
        (validateAmountInput('0,005', AmountFieldPolicy.moneyRequired)
                as AmountInvalid)
            .error,
        AmountError.tooManyDecimals,
      );
      expect(
        (validateAmountInput('1000000001', AmountFieldPolicy.moneyRequired)
                as AmountInvalid)
            .error,
        AmountError.aboveMaximum,
      );
      expect(
        (validateAmountInput('0,01', AmountFieldPolicy.moneyRequired)
                as AmountValid)
            .value,
        0.01,
      );
      expect(
        (validateAmountInput('1000000000', AmountFieldPolicy.moneyRequired)
                as AmountValid)
            .value,
        1000000000,
      );
    });

    test('budget: κενό και μηδέν = σκόπιμη αφαίρεση', () {
      expect(validateAmountInput('', AmountFieldPolicy.budget), isA<AmountEmpty>());
      expect(
        (validateAmountInput('0', AmountFieldPolicy.budget) as AmountValid)
            .value,
        0,
      );
      expect(
        validateAmountInput('abc', AmountFieldPolicy.budget),
        isA<AmountInvalid>(),
      );
    });

    test('initialBalance: κενό/μηδέν επιτρέπονται', () {
      expect(
        validateAmountInput('', AmountFieldPolicy.initialBalance),
        isA<AmountEmpty>(),
      );
      expect(
        (validateAmountInput('0', AmountFieldPolicy.initialBalance)
                as AmountValid)
            .value,
        0,
      );
    });

    test('percentage: ακέραιο 1–50', () {
      expect(
        (validateAmountInput('25', AmountFieldPolicy.percentage)
                as AmountValid)
            .value,
        25,
      );
      expect(
        (validateAmountInput('0', AmountFieldPolicy.percentage)
                as AmountInvalid)
            .error,
        AmountError.zero,
      );
      expect(
        (validateAmountInput('51', AmountFieldPolicy.percentage)
                as AmountInvalid)
            .error,
        AmountError.aboveMaximum,
      );
      expect(
        (validateAmountInput('25,5', AmountFieldPolicy.percentage)
                as AmountInvalid)
            .error,
        AmountError.tooManyDecimals,
      );
    });

    test('converter: εξαίρεση ορίου, έως 10 δεκαδικά', () {
      expect(
        (validateAmountInput('1000000001', AmountFieldPolicy.converter)
                as AmountValid)
            .value,
        1000000001,
      );
      expect(
        (validateAmountInput('1,1234567890', AmountFieldPolicy.converter)
                as AmountValid)
            .value,
        1.123456789,
      );
      expect(
        (validateAmountInput('1,12345678901', AmountFieldPolicy.converter)
                as AmountInvalid)
            .error,
        AmountError.tooManyDecimals,
      );
    });

    test('pricePerLiter / liters: έως 3 δεκαδικά, όχι μηδέν', () {
      expect(
        (validateAmountInput('1,234', AmountFieldPolicy.pricePerLiter)
                as AmountValid)
            .value,
        1.234,
      );
      expect(
        (validateAmountInput('0', AmountFieldPolicy.pricePerLiter)
                as AmountInvalid)
            .error,
        AmountError.zero,
      );
      expect(
        (validateAmountInput('1,2345', AmountFieldPolicy.liters)
                as AmountInvalid)
            .error,
        AmountError.tooManyDecimals,
      );
    });

    test('AUD-056: pricePerLiter έως 4 δεκαδικά', () {
      expect(
        (validateAmountInput('1,2345', AmountFieldPolicy.pricePerLiter)
        as AmountValid)
            .value,
        1.2345,
      );
      expect(
        (validateAmountInput('1,23456', AmountFieldPolicy.pricePerLiter)
        as AmountInvalid)
            .error,
        AmountError.tooManyDecimals,
      );
    });

    test('dimension: μηδέν επιτρέπεται, μέγιστο 100.000', () {
      expect(
        (validateAmountInput('0', AmountFieldPolicy.dimension)
                as AmountValid)
            .value,
        0,
      );
      expect(
        (validateAmountInput('100001', AmountFieldPolicy.dimension)
                as AmountInvalid)
            .error,
        AmountError.aboveMaximum,
      );
    });
  });

  group('parseStoredAmount (αποθηκευμένα δεδομένα)', () {
    test('num περνά άμεσα', () {
      expect(parseStoredAmount(1500.5), 1500.5);
      expect(parseStoredAmount(0), 0);
    });

    test('machine-first: 1.500 = 1,5', () {
      expect(parseStoredAmount('1.500'), 1.5);
      expect(parseStoredAmount('-1.500'), -1.5);
    });

    test('ελληνική γραμματική όταν δεν είναι machine string', () {
      expect(parseStoredAmount('1.500,50'), 1500.5);
      expect(parseStoredAmount('1,5'), 1.5);
      expect(parseStoredAmount('1.500'), 1.5);
    });

    test('μη αναγνώσιμο → null (ποτέ 0.0)', () {
      expect(parseStoredAmount(''), isNull);
      expect(parseStoredAmount('abc'), isNull);
      expect(parseStoredAmount(null), isNull);
      expect(parseStoredAmount(true), isNull);
      expect(parseStoredAmount(double.nan), isNull);
      expect(parseStoredAmount(double.infinity), isNull);
    });

    test('όριο 1 δισ. (συμπεριλαμβανομένου)', () {
      expect(parseStoredAmount(1000000000), 1000000000);
      expect(parseStoredAmount(1000000001), isNull);
      expect(parseStoredAmount('1.000.000.001'), isNull);
    });
  });

  group('AmountParseResult helpers', () {
    test('valueOrNull/isValid', () {
      const valid = AmountValid(5);
      expect(valid.valueOrNull, 5);
      expect(valid.isValid, isTrue);

      const empty = AmountEmpty();
      expect(empty.valueOrNull, isNull);
      expect(empty.isValid, isFalse);

      const invalid = AmountInvalid(AmountError.format);
      expect(invalid.valueOrNull, isNull);
      expect(invalid.isValid, isFalse);
    });
  });
}
