"""Tests del generador: python3 -m unittest discover tools/content"""

import unittest

import build

CMU = build.parse_cmudict(
    """
mother M AH1 DH ER0
baby B EY1 B IY0
airport EH1 R P AO2 R T
hotel HH OW0 T EH1 L
extra EH1 K S T R AH0
bank B AE1 NG K
dog D AO1 G
ice AY1 S
cream K R IY1 M
close K L OW1 S
close(2) K L OW1 Z
""".splitlines()
)


def parse(text):
    return build.parse_words(text.splitlines(), "x.txt")


def problems(text, overrides=None):
    return build.validate(parse(text), CMU, overrides or {})


class ParseTest(unittest.TestCase):
    def test_full_line(self):
        [w] = parse("[home A1 noun]\nel perro (animal) = dog, hound : ¿Tienes perro? / Do you have a dog?")
        self.assertEqual(
            (w.topic, w.cefr, w.pos, w.source, w.hint, w.target, w.alts),
            ("home", "A1", "noun", "el perro", "animal", "dog", ["hound"]),
        )
        self.assertEqual((w.example_source, w.example_target), ("¿Tienes perro?", "Do you have a dog?"))
        self.assertEqual(w.key, "dog.noun")

    def test_minimal_line_comments_and_blanks(self):
        [w] = parse("# nota\n\n[home A1 noun]\nel perro = dog\n")
        self.assertIsNone(w.hint)
        self.assertEqual(w.alts, [])
        self.assertIsNone(w.example_source)

    def test_key_suffix_for_second_meaning(self):
        [w] = parse("[home A1 noun]\nla orilla = bank #river")
        self.assertEqual((w.target, w.key), ("bank", "bank.noun.river"))

    def test_key_from_phrase(self):
        [w] = parse("[idioms B1 phrase]\nestá chupado = it's a piece of cake")
        self.assertEqual(w.key, "it_s_a_piece_of_cake.phrase")

    def test_semicolon_separates_answers_with_commas(self):
        [w] = parse("[idioms B1 phrase]\nde tal palo, tal astilla = like father, like son; a chip off the old block")
        self.assertEqual([w.target, *w.alts], ["like father, like son", "a chip off the old block"])
        [w] = parse("[idioms B1 phrase]\nquien no arriesga, no gana = nothing ventured, nothing gained;")
        self.assertEqual([w.target, *w.alts], ["nothing ventured, nothing gained"])

    def test_register(self):
        [until, dog] = parse("[home A1 conjunction]\nhasta que = until, till [informal] #x : Hola. / Hi.\n"
                             "[home A1 noun]\nel perro = dog")
        self.assertEqual([until.target, *until.alts], ["until", "till"])
        self.assertEqual(until.registers, ["neutral", "informal"])
        self.assertEqual(until.key, "until.conjunction.x")
        self.assertIsNone(dog.registers)
        with self.assertRaisesRegex(build.ContentError, "registro"):
            parse("[home A1 conjunction]\nhasta que = until [formla]")

    def test_bad_lines_name_file_and_line(self):
        for text in ("el perro = dog", "[home A1 noun]\nel perro", "[home A1 noun]\nel perro = dog : Hola",
                     "[home Z1 noun]", "[nada A1 noun]", "[home A1 cosa]"):
            with self.subTest(text), self.assertRaisesRegex(build.ContentError, r"x\.txt:\d"):
                parse(text)


class RankTest(unittest.TestCase):
    def test_topics_are_interleaved_within_level(self):
        words = parse(
            "[home A2 noun]\nel perro = dog\n[home A1 noun]\nla madre = mother\nel bebé = baby\n[food A1 noun]\nel hotel = hotel"
        )
        build.assign_ranks(words)
        self.assertEqual(
            [w.target for w in sorted(words, key=lambda w: w.rank)], ["hotel", "mother", "baby", "dog"]
        )


class IpaTest(unittest.TestCase):
    def ipa(self, text, pos="noun", overrides=None):
        return build.ipa_for(text, f"{text}.{pos}", CMU, overrides or {})

    def test_stress_and_vowels(self):
        self.assertEqual(self.ipa("mother"), "/ˈmʌðər/")
        self.assertEqual(self.ipa("baby"), "/ˈbeɪbi/")
        self.assertEqual(self.ipa("airport"), "/ˈɛrˌpɔːrt/")
        self.assertEqual(self.ipa("hotel"), "/hoʊˈtɛl/")
        self.assertEqual(self.ipa("extra"), "/ˈɛkstrə/")

    def test_compound_boundary_and_final_ow(self):
        self.assertEqual(build.arpabet_to_ipa("B AE1 TH . R UW2 M"), "ˈbæθˌruːm")
        self.assertEqual(build.arpabet_to_ipa("P AH0 T EY1 T OW2"), "pəˈteɪtoʊ")

    def test_weak_secondary_stress_is_dropped(self):
        self.assertEqual(build.arpabet_to_ipa("IH2 M P AO1 R T AH0 N T"), "ɪmˈpɔːrtənt")
        self.assertEqual(build.arpabet_to_ipa("K AH1 M P AH0 N IY2"), "ˈkʌmpəni")
        self.assertEqual(build.arpabet_to_ipa("IH2 N F ER0 M EY1 SH AH0 N"), "ˌɪnfərˈmeɪʃən")

    def test_r_opens_the_next_syllable(self):
        self.assertEqual(build.arpabet_to_ipa("G ER0 IH1 L AH0"), "ɡəˈrɪlə")
        self.assertEqual(build.arpabet_to_ipa("M EH1 M ER0 AY2 Z"), "ˈmɛməˌraɪz")

    def test_accented_word_is_one_token(self):
        self.assertEqual(build.tokens("Résumé, it's"), ["résumé", "it's"])

    def test_no_stress_mark_on_one_syllable(self):
        self.assertEqual(self.ipa("bank"), "/bæŋk/")

    def test_several_words(self):
        self.assertEqual(self.ipa("ice cream"), "/aɪs kriːm/")

    def test_override_and_missing(self):
        self.assertEqual(self.ipa("close", "verb", {"close.verb": "K L OW1 Z"}), "/kloʊz/")
        self.assertIsNone(self.ipa("xyzzy"))


class ValidateTest(unittest.TestCase):
    def assertProblem(self, text, expected):
        self.assertTrue(any(expected in p for p in problems(text)), problems(text))

    def test_good(self):
        self.assertEqual(problems("[home A1 noun]\nel perro = dog\nel banco (dinero) = bank"), [])

    def test_article(self):
        self.assertProblem("[home A1 noun]\nperro = dog", "artículo")
        self.assertEqual(problems("[home A1 noun*]\nperro = dog"), [])

    def test_duplicate_key(self):
        self.assertProblem("[home A1 noun]\nel perro = dog\nel can = dog", "clave repetida")

    def test_same_prompt_needs_distinct_hints(self):
        self.assertProblem("[home A1 noun]\nel banco = bank\nel banco (asiento) = dog", "pista")
        self.assertProblem("[home A1 noun]\nel banco (x) = bank\nEl banco (x) = dog", "pista")
        self.assertEqual(problems("[home A1 noun]\nel banco (dinero) = bank\nel banco (asiento) = dog"), [])

    def test_hint_with_answer(self):
        self.assertProblem("[home A1 noun]\nel perro (hot dog) = dog", "contiene la respuesta")

    def test_leading_article_or_to(self):
        self.assertProblem("[home A1 noun]\nel perro = the dog", "empieza por")
        self.assertProblem("[home A1 noun]\nel perro = dog, a hound", "empieza por")
        self.assertProblem("[home A1 verb]\nladrar = to dog", "empieza por")
        # El artículo forma parte de la expresión.
        self.assertEqual(problems("[home A1 phrase]\nun perro = a dog", {"a": "AH0"}), [])
        # El corrector también compara la respuesta entera: «to date» vale.
        self.assertEqual(problems("[time A1 adverb]\nhasta la fecha = to dog", {"to": "T UW1"}), [])

    def test_repeated_answer(self):
        self.assertProblem("[home A1 noun]\nel perro = dog, Dog", "respuesta repetida")

    def test_missing_ipa(self):
        self.assertProblem("[home A1 noun]\nla cosa = xyzzy", "fonética")


class SqlTest(unittest.TestCase):
    def test_registers_are_exported(self):
        words = parse("[home A1 conjunction]\nel perro = dog [formal], baby\n[home A1 noun]\nla madre = mother")
        build.assign_ranks(words)
        sql = build.to_sql(words, CMU, {})
        self.assertEqual(sql.count('"registers": ["formal", "neutral"]'), 1)
        self.assertEqual(sql.count('"registers"'), 1)

    def test_quotes_are_safe(self):
        words = parse("[home A1 noun]\nel perro = dog : ¿Qué tal? / It's a dog. $json$")
        build.assign_ranks(words)
        with self.assertRaises(build.ContentError):
            build.to_sql(words, CMU, {})
        words[0].example_target = "It's a dog."
        sql = build.to_sql(words, CMU, {})
        self.assertIn("It's a dog.", sql)
        self.assertIn("select public.import_content('es', 'en', $json$", sql)


if __name__ == "__main__":
    unittest.main()
