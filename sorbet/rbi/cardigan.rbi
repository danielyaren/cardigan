# typed: strict
# frozen_string_literal: true

module Cardigan
  ChildNode = T.type_alias { T.any(Cardigan::Element, Cardigan::Text, Cardigan::Raw) }
  Node = T.type_alias { T.any(Cardigan::Element, Cardigan::Text, Cardigan::Raw, String, Integer, Float) }
  ClassItem = T.type_alias { T.nilable(T.any(String, Symbol, Integer, Float, T::Boolean, Cardigan::StyleRule)) }
  ClassArg = T.type_alias { T.nilable(T.any(String, Symbol, Integer, Float, T::Boolean, Cardigan::StyleRule, T::Array[Cardigan::ClassItem])) }
  AttrValue = T.type_alias { Cardigan::ClassArg }
  Key = T.type_alias { T.nilable(T.any(String, Integer)) }
  RouteModule = T.type_alias { T::Module[T.anything] }
  RouteParam = T.type_alias { T.any(String, T::Array[String]) }
  StyleValue = T.type_alias { T.nilable(T.any(String, Integer, Float)) }
  StyleDeclarations = T.type_alias { T::Hash[T.any(Symbol, String), T.any(T.nilable(T.any(String, Integer, Float)), T::Hash[T.any(Symbol, String), T.untyped])] }
end
